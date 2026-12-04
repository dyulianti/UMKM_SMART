import 'package:umkm_smart_assistant/main.dart';

void seedTestData(UmkmStore store) {
  final now = store.clock();
  store.profile = const BusinessProfile(
    businessName: 'Kafe Ayem',
    ownerName: 'Dewi Yulianti',
    category: 'Makanan & minuman',
    address: 'Bandung',
    phone: '081234567890',
  );

  store.users.add(
    UserAccount(
      id: 'u1',
      name: 'Dewi Yulianti',
      username: 'dewi',
      role: 'Pemilik',
      passwordHash: UserAccount.hashPassword('u1', '123456'),
      createdAt: now,
    ),
  );
  store.products.addAll(const [
    Product(
      id: 'p1',
      name: 'Brownies Cokelat',
      category: 'Makanan Ringan',
      cost: 15000,
      price: 25000,
      stock: 24,
      minStock: 5,
    ),
    Product(
      id: 'p2',
      name: 'Cookies Butter',
      category: 'Makanan Ringan',
      cost: 9000,
      price: 15000,
      stock: 4,
      minStock: 5,
    ),
    Product(
      id: 'p3',
      name: 'Donat Gula',
      category: 'Makanan',
      cost: 5000,
      price: 10000,
      stock: 18,
      minStock: 5,
    ),
    Product(
      id: 'p4',
      name: 'Kopi Susu Aren',
      category: 'Minuman',
      cost: 8000,
      price: 18000,
      stock: 32,
      minStock: 8,
    ),
    Product(
      id: 'p5',
      name: 'Matcha Latte',
      category: 'Minuman',
      cost: 11000,
      price: 23000,
      stock: 3,
      minStock: 5,
    ),
    Product(
      id: 'p6',
      name: 'Croissant Butter',
      category: 'Makanan',
      cost: 12000,
      price: 22000,
      stock: 12,
      minStock: 4,
    ),
  ]);
  for (var day = 0; day < 14; day++) {
    for (var n = 0; n < (day == 0 ? 5 : 2 + day % 3); n++) {
      final p = store.products[(day + n) % store.products.length];
      store.sales.add(
        Sale(
          id: 'AY-${1048 - day * 5 - n}',
          payment: ['QRIS', 'Tunai'][n % 2],
          date: DateTime(
            now.year,
            now.month,
            now.day - day,
            day == 0 ? now.hour : 10 + n,
            day == 0 ? (now.minute - n * 5).clamp(0, 59) : 15,
          ),
          recordedBy: 'Dewi Yulianti',
          items: [
            SaleItem(
              productId: p.id,
              name: p.name,
              quantity: 2 + (day + n) % 4,
              price: p.price,
              cost: p.cost,
            ),
          ],
        ),
      );
    }
  }
  store.expenses.addAll([
    Expense(
      id: 'e1',
      category: 'Operasional',
      note: 'Kemasan takeaway',
      amount: 25000,
      date: now,
    ),
    Expense(
      id: 'e2',
      category: 'Operasional',
      note: 'Listrik dan air',
      amount: 65000,
      date: now.subtract(const Duration(days: 2)),
    ),
    Expense(
      id: 'e3',
      category: 'Transportasi',
      note: 'Pengiriman pesanan',
      amount: 20000,
      date: now.subtract(const Duration(days: 4)),
    ),
  ]);
}
