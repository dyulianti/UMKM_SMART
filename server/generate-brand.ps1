Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$paths = @(
    @{ Color='#D9F279'; Data='M31,31H77L84,47H24Z'; Points=@(31,31,77,31,84,47,24,47) },
    @{ Color='#FFFFFF'; Data='M29,51H79V79H29Z'; Points=@(29,51,79,51,79,79,29,79) },
    @{ Color='#183D35'; Data='M35,51H73V73H35Z'; Points=@(35,51,73,51,73,73,35,73) },
    @{ Color='#D9F279'; Data='M39,67L49,57L56,62L63,55H59V50H72V63H67V59L57,69L50,64L43,71Z'; Points=@(39,67,49,57,56,62,63,55,59,55,59,50,72,50,72,63,67,63,67,59,57,69,50,64,43,71) }
)
$svgPaths = ($paths | ForEach-Object { '<path fill="'+$_.Color+'" d="'+$_.Data+'"/>' }) -join "`n"
$vectorPaths = ($paths | ForEach-Object { '<path android:fillColor="'+$_.Color+'" android:pathData="'+$_.Data+'" />' }) -join "`n"
$vectorStart = '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">'
[IO.File]::WriteAllText("$root/web/icons/app-icon.svg", '<svg xmlns="http://www.w3.org/2000/svg" width="108" height="108" viewBox="0 0 108 108"><rect width="108" height="108" rx="24" fill="#183D35"/>' + $svgPaths + '</svg>')
[IO.File]::WriteAllText("$root/android/app/src/main/res/drawable/ic_launcher_foreground.xml", $vectorStart + $vectorPaths + '</vector>')
[IO.File]::WriteAllText("$root/android/app/src/main/res/mipmap-anydpi/ic_launcher.xml", $vectorStart + '<path android:fillColor="#183D35" android:pathData="M0,0H108V108H0Z"/>' + $vectorPaths + '</vector>')
$outputs = @{
 'assets/branding/umkm-assistant.png'=512; 'web/icons/Icon-192.png'=192;
 'web/icons/Icon-512.png'=512; 'web/icons/Icon-maskable-192.png'=192;
 'web/icons/Icon-maskable-512.png'=512; 'web/favicon.png'=64;
 'android/app/src/main/res/mipmap-mdpi/ic_launcher.png'=48;
 'android/app/src/main/res/mipmap-hdpi/ic_launcher.png'=72;
 'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png'=96;
 'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png'=144;
 'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'=192
}
foreach ($entry in $outputs.GetEnumerator()) {
 $size = $entry.Value
 $bitmap = New-Object Drawing.Bitmap ($size * 4),($size * 4)
 $graphics = [Drawing.Graphics]::FromImage($bitmap)
 $graphics.Clear([Drawing.ColorTranslator]::FromHtml('#183D35'))
 $graphics.SmoothingMode = 'AntiAlias'
 $graphics.ScaleTransform(($size * 4 / 108),($size * 4 / 108))
 foreach ($shape in $paths) {
  $points = for ($i=0; $i -lt $shape.Points.Count; $i+=2) { New-Object Drawing.PointF $shape.Points[$i],$shape.Points[$i+1] }
  $brush = New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml($shape.Color))
  $graphics.FillPolygon($brush, [Drawing.PointF[]]$points)
  $brush.Dispose()
 }
 $small = New-Object Drawing.Bitmap $size,$size
 $out = [Drawing.Graphics]::FromImage($small)
 $out.InterpolationMode = 'HighQualityBicubic'
 $out.DrawImage($bitmap,0,0,$size,$size)
 $target = Join-Path $root $entry.Key
 [IO.Directory]::CreateDirectory((Split-Path $target -Parent)) | Out-Null
 $small.Save($target,[Drawing.Imaging.ImageFormat]::Png)
 $out.Dispose(); $small.Dispose(); $graphics.Dispose(); $bitmap.Dispose()
}
