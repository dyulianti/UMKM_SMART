import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'store.dart';

class PaymentBreakdown {
  final String method;
  final int count;
  final int amount;
  final double percent;
  const PaymentBreakdown({
    required this.method,
    required this.count,
    required this.amount,
    required this.percent,
  });
}

class ExpenseBreakdown {
  final String category;
  final int count;
  final int amount;
  final double percent;
  const ExpenseBreakdown({
    required this.category,
    required this.count,
    required this.amount,
    required this.percent,
  });
}

class ProductPerformance {
  final String productId;
  final String name;
  final String category;
  final int cost;
  final int price;
  final int unitsSold;
  final int revenue;
  final int costTotal;
  final double revenueSharePercent;
  final int currentStock;
  final int minStock;

  const ProductPerformance({
    required this.productId,
    required this.name,
    required this.category,
    required this.cost,
    required this.price,
    required this.unitsSold,
    required this.revenue,
    required this.costTotal,
    required this.revenueSharePercent,
    required this.currentStock,
    required this.minStock,
  });

  int get profit => revenue - costTotal;
  double get unitMarginPercent =>
      price == 0 ? 0 : ((price - cost) / price) * 100;
  String get stockStatus =>
      currentStock == 0
          ? 'Habis'
          : currentStock <= minStock
          ? 'Stok Menipis'
          : 'Aman';
}

class BusinessAnalytics {
  final BusinessSummary summary;
  final List<PaymentBreakdown> payments;
  final List<ExpenseBreakdown> expenseCategories;
  final List<ProductPerformance> productPerformances;
  final double targetAchievementPercent;

  BusinessAnalytics({
    required this.summary,
    required this.payments,
    required this.expenseCategories,
    required this.productPerformances,
    required this.targetAchievementPercent,
  });

  factory BusinessAnalytics.fromStore(
    UmkmStore store,
    BusinessPeriod period, {
    BusinessSummary? summaryOverride,
  }) {
    final summary = summaryOverride ?? store.summary(period);
    final revenue = summary.revenue;
    final spending = summary.spending;

    final paymentMethods = <String>{
      'Tunai',
      'QRIS',
      'Transfer BNI',
      ...summary.sales.map((s) => s.payment),
    };
    final paymentList = <PaymentBreakdown>[];
    for (final method in paymentMethods) {
      final matching = summary.sales.where((s) => s.payment == method).toList();
      if (method == 'Transfer BNI' && matching.isEmpty) continue;
      final amount = matching.fold<int>(0, (sum, s) => sum + s.total);
      paymentList.add(
        PaymentBreakdown(
          method: method,
          count: matching.length,
          amount: amount,
          percent: revenue == 0 ? 0 : (amount / revenue) * 100,
        ),
      );
    }

    final expenseMap = <String, (int, int)>{};
    for (final e in summary.expenses) {
      final prev = expenseMap[e.category];
      expenseMap[e.category] = (
        (prev?.$1 ?? 0) + 1,
        (prev?.$2 ?? 0) + e.amount,
      );
    }
    final expenseList =
        expenseMap.entries
            .map(
              (entry) => ExpenseBreakdown(
                category: entry.key,
                count: entry.value.$1,
                amount: entry.value.$2,
                percent: spending == 0 ? 0 : (entry.value.$2 / spending) * 100,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    final soldMap = <String, (String, int, int, int)>{};
    for (final sale in summary.sales) {
      for (final item in sale.items) {
        final prev = soldMap[item.productId];
        soldMap[item.productId] = (
          item.name,
          (prev?.$2 ?? 0) + item.quantity,
          (prev?.$3 ?? 0) + item.total,
          (prev?.$4 ?? 0) + item.cost * item.quantity,
        );
      }
    }

    final seenIds = <String>{};
    final perfList = <ProductPerformance>[];
    for (final p in store.products) {
      seenIds.add(p.id);
      final sold = soldMap[p.id];
      final itemRev = sold?.$3 ?? 0;
      perfList.add(
        ProductPerformance(
          productId: p.id,
          name: p.name,
          category: p.category,
          cost: p.cost,
          price: p.price,
          unitsSold: sold?.$2 ?? 0,
          revenue: itemRev,
          costTotal: sold?.$4 ?? 0,
          revenueSharePercent: revenue == 0 ? 0 : (itemRev / revenue) * 100,
          currentStock: p.stock,
          minStock: p.minStock,
        ),
      );
    }
    for (final entry in soldMap.entries) {
      if (seenIds.contains(entry.key)) continue;
      final itemRev = entry.value.$3;
      final itemQty = entry.value.$2;
      final itemCost = entry.value.$4;
      perfList.add(
        ProductPerformance(
          productId: entry.key,
          name: '${entry.value.$1} (Dihapus)',
          category: '-',
          cost: itemQty == 0 ? 0 : itemCost ~/ itemQty,
          price: itemQty == 0 ? 0 : itemRev ~/ itemQty,
          unitsSold: itemQty,
          revenue: itemRev,
          costTotal: itemCost,
          revenueSharePercent: revenue == 0 ? 0 : (itemRev / revenue) * 100,
          currentStock: 0,
          minStock: 0,
        ),
      );
    }
    perfList.sort((a, b) => b.revenue.compareTo(a.revenue));

    final monthRev = store.summary(BusinessPeriod.month).revenue;
    final targetPct =
        store.monthlyTarget <= 0 ? 0.0 : (monthRev / store.monthlyTarget) * 100;

    return BusinessAnalytics(
      summary: summary,
      payments: paymentList,
      expenseCategories: expenseList,
      productPerformances: perfList,
      targetAchievementPercent: targetPct,
    );
  }
}

String _safeSpreadsheetText(String value) {
  final numeric = RegExp(r'^-?\d+(\.\d+)?$').hasMatch(value);
  return !numeric && RegExp(r'^\s*[=+@\-]').hasMatch(value) ? "'$value" : value;
}

String _csvCell(String value) {
  final safe = _safeSpreadsheetText(value);
  return '"${safe.replaceAll('"', '""')}"';
}

String _fmtDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String _fmtPct(double value) => '${value.toStringAsFixed(1)}%';

String buildReportCsv(UmkmStore store, BusinessPeriod period) {
  final analytics = BusinessAnalytics.fromStore(store, period);
  final data = analytics.summary;
  final now = store.clock();
  final rows = <List<String>>[
    ['Laporan UMKM assistant', store.profile.businessName],
    ['Pemilik', store.profile.ownerName],
    [
      'Periode',
      '${_fmtDate(period.start(now))} - ${_fmtDate(now)} (${period.label})',
    ],
    ['Diekspor oleh', store.currentUser?.name ?? store.profile.ownerName],
    [],
    ['RINGKASAN KEUANGAN & PERSENTASE', 'Nilai', 'Persentase'],
    ['Omzet', '${data.revenue}', '100.0%'],
    ['Modal produk terjual', '${data.costs}', _fmtPct(data.costRatioPercent)],
    ['Laba kotor', '${data.grossProfit}', _fmtPct(data.grossMarginPercent)],
    ['Pengeluaran', '${data.spending}', _fmtPct(data.expenseRatioPercent)],
    ['Laba bersih', '${data.profit}', _fmtPct(data.netMarginPercent)],
    [
      'Pencapaian target bulanan',
      '${store.monthlyTarget}',
      _fmtPct(analytics.targetAchievementPercent),
    ],
    [],
    ['METODE PEMBAYARAN', 'Jumlah Transaksi', 'Nominal', 'Persentase'],
    for (final p in analytics.payments)
      [p.method, '${p.count}', '${p.amount}', _fmtPct(p.percent)],
    [],
    ['KATEGORI PENGELUARAN', 'Jumlah Catatan', 'Nominal', 'Persentase'],
    for (final e in analytics.expenseCategories)
      [e.category, '${e.count}', '${e.amount}', _fmtPct(e.percent)],
    [],
    [
      'PERFORMA PRODUK & STOK',
      'Kategori',
      'Harga Modal',
      'Harga Jual',
      'Margin (%)',
      'Unit Terjual',
      'Omzet Produk',
      'Kontribusi Omzet (%)',
      'Stok Saat Ini',
      'Status Stok',
    ],
    for (final pr in analytics.productPerformances)
      [
        pr.name,
        pr.category,
        '${pr.cost}',
        '${pr.price}',
        _fmtPct(pr.unitMarginPercent),
        '${pr.unitsSold}',
        '${pr.revenue}',
        _fmtPct(pr.revenueSharePercent),
        '${pr.currentStock}',
        pr.stockStatus,
      ],
    [],
    [
      'Jenis',
      'Nomor',
      'Tanggal',
      'Keterangan',
      'Jumlah unit',
      'Nominal',
      'Pembayaran / kategori',
      'Laba',
      'Margin (%)',
      'Kasir / Pengguna',
    ],
    for (final s in data.sales)
      [
        'Penjualan',
        s.id,
        s.date.toIso8601String(),
        s.productName,
        '${s.quantity}',
        '${s.total}',
        s.payment,
        '${s.profit}',
        _fmtPct(s.total == 0 ? 0 : (s.profit / s.total) * 100),
        s.recordedBy ?? '-',
      ],
    for (final e in data.expenses)
      [
        'Pengeluaran',
        e.id,
        e.date.toIso8601String(),
        e.note,
        '',
        '${e.amount}',
        e.category,
        '',
        _fmtPct(data.spending == 0 ? 0 : (e.amount / data.spending) * 100),
        '',
      ],
  ];
  return rows.map((r) => r.map(_csvCell).join(',')).join('\r\n');
}

Uint8List buildReportWorkbookBytes(
  UmkmStore store,
  BusinessPeriod period, {
  bool includeAllHistory = false,
}) {
  final excel = Excel.createExcel();
  const summarySheetName = 'Ringkasan & Persentase';
  final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
  excel.rename(defaultSheet, summarySheetName);

  final analytics = BusinessAnalytics.fromStore(
    store,
    period,
    summaryOverride:
        includeAllHistory
            ? BusinessSummary(List.of(store.sales), List.of(store.expenses))
            : null,
  );
  final data = analytics.summary;
  final now = store.clock();

  final headerStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.white,
    backgroundColorHex: ExcelColor.fromHexString('FF183D35'),
  );
  final sectionStyle = CellStyle(
    bold: true,
    fontColorHex: ExcelColor.fromHexString('FF183D35'),
    backgroundColorHex: ExcelColor.fromHexString('FFEAF0DF'),
  );
  final boldStyle = CellStyle(bold: true);
  final pctStyle = CellStyle(numberFormat: NumFormat.standard_10);
  final boldPctStyle = CellStyle(
    bold: true,
    numberFormat: NumFormat.standard_10,
  );
  final moneyStyle = CellStyle(numberFormat: NumFormat.standard_3);
  final boldMoneyStyle = CellStyle(
    bold: true,
    numberFormat: NumFormat.standard_3,
  );

  double asFraction(double pct) =>
      double.parse((pct / 100.0).toStringAsFixed(4));

  void writeStyledRow(
    Sheet sheet,
    int rowIndex,
    List<CellValue> values, {
    CellStyle? style,
  }) {
    for (var col = 0; col < values.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIndex),
      );
      cell.value = values[col];
      if (style != null) cell.cellStyle = style;
    }
  }

  // Sheet 1: Ringkasan & Persentase
  final s1 = excel[summarySheetName];
  var r = 0;
  writeStyledRow(s1, r++, [
    TextCellValue('LAPORAN USAHA TERINTEGRASI - RUANG USAHA'),
  ], style: headerStyle);
  writeStyledRow(s1, r++, [
    TextCellValue('Nama Usaha'),
    TextCellValue(_safeSpreadsheetText(store.profile.businessName)),
  ]);
  writeStyledRow(s1, r++, [
    TextCellValue('Pemilik'),
    TextCellValue(_safeSpreadsheetText(store.profile.ownerName)),
  ]);
  writeStyledRow(s1, r++, [
    TextCellValue('Periode'),
    TextCellValue(
      includeAllHistory
          ? 'Semua data hingga ${_fmtDate(now)}'
          : '${_fmtDate(period.start(now))} s.d. ${_fmtDate(now)} (${period.label})',
    ),
  ]);
  writeStyledRow(s1, r++, [
    TextCellValue('Diekspor Oleh'),
    TextCellValue(
      _safeSpreadsheetText(store.currentUser?.name ?? store.profile.ownerName),
    ),
  ]);
  r++;

  writeStyledRow(s1, r++, [
    TextCellValue('RINGKASAN KEUANGAN'),
    TextCellValue('Nominal (Rp)'),
    TextCellValue('Persentase (%)'),
  ], style: sectionStyle);

  void addMetricRow(String label, int amount, double pct, {bool bold = false}) {
    writeStyledRow(s1, r, [
      TextCellValue(label),
      IntCellValue(amount),
      DoubleCellValue(asFraction(pct)),
    ], style: bold ? boldStyle : null);
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r)).cellStyle =
        bold ? boldMoneyStyle : moneyStyle;
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r)).cellStyle =
        bold ? boldPctStyle : pctStyle;
    r++;
  }

  addMetricRow(
    'Omzet Penjualan',
    data.revenue,
    data.revenue > 0 ? 100.0 : 0.0,
    bold: true,
  );
  addMetricRow('Modal Produk Terjual', data.costs, data.costRatioPercent);
  addMetricRow('Laba Kotor', data.grossProfit, data.grossMarginPercent);
  addMetricRow('Biaya Pengeluaran', data.spending, data.expenseRatioPercent);
  addMetricRow('Laba Bersih', data.profit, data.netMarginPercent, bold: true);
  addMetricRow(
    'Target Omzet Bulanan',
    store.monthlyTarget,
    analytics.targetAchievementPercent,
  );
  writeStyledRow(s1, r++, [
    TextCellValue('Total Transaksi Penjualan'),
    IntCellValue(data.sales.length),
    TextCellValue('${data.units} unit terjual'),
  ]);
  r++;

  writeStyledRow(s1, r++, [
    TextCellValue('METODE PEMBAYARAN'),
    TextCellValue('Jumlah Transaksi'),
    TextCellValue('Nominal (Rp)'),
    TextCellValue('Persentase (%)'),
  ], style: sectionStyle);
  for (final p in analytics.payments) {
    writeStyledRow(s1, r, [
      TextCellValue(p.method),
      IntCellValue(p.count),
      IntCellValue(p.amount),
      DoubleCellValue(asFraction(p.percent)),
    ]);
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r)).cellStyle =
        moneyStyle;
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: r)).cellStyle =
        pctStyle;
    r++;
  }
  r++;

  writeStyledRow(s1, r++, [
    TextCellValue('KATEGORI PENGELUARAN'),
    TextCellValue('Jumlah Catatan'),
    TextCellValue('Nominal (Rp)'),
    TextCellValue('Persentase (%)'),
  ], style: sectionStyle);
  for (final e in analytics.expenseCategories) {
    writeStyledRow(s1, r, [
      TextCellValue(e.category),
      IntCellValue(e.count),
      IntCellValue(e.amount),
      DoubleCellValue(asFraction(e.percent)),
    ]);
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: r)).cellStyle =
        moneyStyle;
    s1.cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: r)).cellStyle =
        pctStyle;
    r++;
  }
  s1.setColumnWidth(0, 30);
  s1.setColumnWidth(1, 20);
  s1.setColumnWidth(2, 18);
  s1.setColumnWidth(3, 18);

  // Sheet 2: Histori Penjualan
  final s2 = excel['Histori Penjualan'];
  writeStyledRow(s2, 0, [
    TextCellValue('No. Transaksi'),
    TextCellValue('Tanggal'),
    TextCellValue('Waktu'),
    TextCellValue('Produk'),
    TextCellValue('Total Unit'),
    TextCellValue('Modal (Rp)'),
    TextCellValue('Penjualan (Rp)'),
    TextCellValue('Laba Kotor (Rp)'),
    TextCellValue('Margin (%)'),
    TextCellValue('Pembayaran'),
    TextCellValue('Kasir / Pengguna'),
  ], style: headerStyle);
  for (var i = 0; i < data.sales.length; i++) {
    final sale = data.sales[i];
    final row = i + 1;
    final margin = sale.total == 0 ? 0.0 : (sale.profit / sale.total) * 100;
    writeStyledRow(s2, row, [
      TextCellValue(sale.id),
      TextCellValue(_fmtDate(sale.date)),
      TextCellValue(_fmtTime(sale.date)),
      TextCellValue(_safeSpreadsheetText(sale.productName)),
      IntCellValue(sale.quantity),
      IntCellValue(sale.costTotal),
      IntCellValue(sale.total),
      IntCellValue(sale.profit),
      DoubleCellValue(asFraction(margin)),
      TextCellValue(sale.payment),
      TextCellValue(_safeSpreadsheetText(sale.recordedBy ?? '-')),
    ]);
    for (final col in [5, 6, 7]) {
      s2
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
          .cellStyle = moneyStyle;
    }
    s2
        .cell(CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: row))
        .cellStyle = pctStyle;
  }
  for (var c = 0; c < 11; c++) {
    s2.setColumnWidth(c, c == 3 ? 32 : 16);
  }

  // Sheet 3: Detail Item Terjual
  final s3 = excel['Detail Item'];
  writeStyledRow(s3, 0, [
    TextCellValue('No. Transaksi'),
    TextCellValue('Tanggal'),
    TextCellValue('Nama Produk'),
    TextCellValue('Qty'),
    TextCellValue('Harga Satuan (Rp)'),
    TextCellValue('Modal Satuan (Rp)'),
    TextCellValue('Subtotal (Rp)'),
    TextCellValue('Total Modal (Rp)'),
    TextCellValue('Laba Item (Rp)'),
    TextCellValue('Margin (%)'),
  ], style: headerStyle);
  var itemRow = 1;
  for (final sale in data.sales) {
    for (final item in sale.items) {
      final itemCost = item.cost * item.quantity;
      final itemProfit = item.total - itemCost;
      final margin = item.total == 0 ? 0.0 : (itemProfit / item.total) * 100;
      writeStyledRow(s3, itemRow, [
        TextCellValue(sale.id),
        TextCellValue(_fmtDate(sale.date)),
        TextCellValue(_safeSpreadsheetText(item.name)),
        IntCellValue(item.quantity),
        IntCellValue(item.price),
        IntCellValue(item.cost),
        IntCellValue(item.total),
        IntCellValue(itemCost),
        IntCellValue(itemProfit),
        DoubleCellValue(asFraction(margin)),
      ]);
      for (final col in [4, 5, 6, 7, 8]) {
        s3
            .cell(
              CellIndex.indexByColumnRow(columnIndex: col, rowIndex: itemRow),
            )
            .cellStyle = moneyStyle;
      }
      s3
          .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: itemRow))
          .cellStyle = pctStyle;
      itemRow++;
    }
  }
  for (var c = 0; c < 10; c++) {
    s3.setColumnWidth(c, c == 2 ? 28 : 16);
  }

  // Sheet 4: Histori Pengeluaran
  final s4 = excel['Histori Pengeluaran'];
  writeStyledRow(s4, 0, [
    TextCellValue('No. Pengeluaran'),
    TextCellValue('Tanggal'),
    TextCellValue('Kategori'),
    TextCellValue('Catatan'),
    TextCellValue('Nominal (Rp)'),
    TextCellValue('% Pengeluaran'),
  ], style: headerStyle);
  for (var i = 0; i < data.expenses.length; i++) {
    final exp = data.expenses[i];
    final row = i + 1;
    final pct = data.spending == 0 ? 0.0 : (exp.amount / data.spending) * 100;
    writeStyledRow(s4, row, [
      TextCellValue(exp.id),
      TextCellValue(_fmtDate(exp.date)),
      TextCellValue(_safeSpreadsheetText(exp.category)),
      TextCellValue(_safeSpreadsheetText(exp.note)),
      IntCellValue(exp.amount),
      DoubleCellValue(asFraction(pct)),
    ]);
    s4
        .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: row))
        .cellStyle = moneyStyle;
    s4
        .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: row))
        .cellStyle = pctStyle;
  }
  for (var c = 0; c < 6; c++) {
    s4.setColumnWidth(c, c == 3 ? 30 : 18);
  }

  // Sheet 5: Produk & Persentase
  final s5 = excel['Produk & Persentase'];
  writeStyledRow(s5, 0, [
    TextCellValue('ID Produk'),
    TextCellValue('Nama Produk'),
    TextCellValue('Kategori'),
    TextCellValue('Harga Modal (Rp)'),
    TextCellValue('Harga Jual (Rp)'),
    TextCellValue('Margin/Unit (Rp)'),
    TextCellValue('Margin Produk (%)'),
    TextCellValue('Unit Terjual'),
    TextCellValue('Omzet Produk (Rp)'),
    TextCellValue('Kontribusi Omzet (%)'),
    TextCellValue('Laba Produk (Rp)'),
    TextCellValue('Stok Saat Ini'),
    TextCellValue('Stok Minimum'),
    TextCellValue('Status Stok'),
  ], style: headerStyle);
  for (var i = 0; i < analytics.productPerformances.length; i++) {
    final pr = analytics.productPerformances[i];
    final row = i + 1;
    writeStyledRow(s5, row, [
      TextCellValue(pr.productId),
      TextCellValue(_safeSpreadsheetText(pr.name)),
      TextCellValue(_safeSpreadsheetText(pr.category)),
      IntCellValue(pr.cost),
      IntCellValue(pr.price),
      IntCellValue(pr.price - pr.cost),
      DoubleCellValue(asFraction(pr.unitMarginPercent)),
      IntCellValue(pr.unitsSold),
      IntCellValue(pr.revenue),
      DoubleCellValue(asFraction(pr.revenueSharePercent)),
      IntCellValue(pr.profit),
      IntCellValue(pr.currentStock),
      IntCellValue(pr.minStock),
      TextCellValue(pr.stockStatus),
    ]);
    for (final col in [3, 4, 5, 8, 10]) {
      s5
          .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
          .cellStyle = moneyStyle;
    }
    s5
        .cell(CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: row))
        .cellStyle = pctStyle;
    s5
        .cell(CellIndex.indexByColumnRow(columnIndex: 9, rowIndex: row))
        .cellStyle = pctStyle;
  }
  for (var c = 0; c < 14; c++) {
    s5.setColumnWidth(c, c == 1 ? 26 : 16);
  }

  final bytes = excel.encode();
  return Uint8List.fromList(bytes ?? const []);
}
