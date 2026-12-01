<# : batch part
@echo off
set "APP_PATH=%~f0"
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "iex ([IO.File]::ReadAllText($env:APP_PATH))"
exit /b
: end of batch part #>

# =====================================================================
#  Анализатор диска — тёмное оконное приложение (WinForms).
#  Только смотрит и показывает. Ничего не удаляет и не меняет.
#  https://github.com/zena-grai/AnalizatorDisc
# =====================================================================

# При каждом изменении, которое заливается на GitHub, увеличивай версию:
# по ней программа понимает, что пора обновиться.
$AppVersion = '1.3.6'
$RepoUrl    = 'https://github.com/zena-grai/AnalizatorDisc'
$RawUrl     = 'https://raw.githubusercontent.com/zena-grai/AnalizatorDisc/main/DiskAnalyzer.bat'

$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

try {
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;

public static class Native {
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int val, int size);
    [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h, string app, string id);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, string l);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern int SetCurrentProcessExplicitAppUserModelID(string id);

    // Своё имя приложения для панели задач: иначе Windows группирует окно с PowerShell и берёт его иконку.
    public static void AppId(string id) { try { SetCurrentProcessExplicitAppUserModelID(id); } catch {} }

    public static void DarkTitleBar(IntPtr h) {
        int on = 1;
        try { if (DwmSetWindowAttribute(h, 20, ref on, 4) != 0) DwmSetWindowAttribute(h, 19, ref on, 4); } catch {}
    }
    public static void DarkScroll(IntPtr h) { try { SetWindowTheme(h, "DarkMode_Explorer", null); } catch {} }
    public static void Cue(IntPtr h, string text) { try { SendMessage(h, 0x1501, (IntPtr)1, text); } catch {} }

    [StructLayout(LayoutKind.Sequential)]
    private struct BY_HANDLE_FILE_INFORMATION {
        public uint FileAttributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME CreationTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastAccessTime;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWriteTime;
        public uint VolumeSerialNumber;
        public uint FileSizeHigh;
        public uint FileSizeLow;
        public uint NumberOfLinks;
        public uint FileIndexHigh;
        public uint FileIndexLow;
    }
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern IntPtr CreateFile(string name, uint access, uint share, IntPtr security, uint creation, uint flags, IntPtr template);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool GetFileInformationByHandle(IntPtr handle, out BY_HANDLE_FILE_INFORMATION info);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr handle);
    public static string FileId(string path) {
        IntPtr h = CreateFile(path, 0, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero);
        if (h == new IntPtr(-1)) return null;
        try {
            BY_HANDLE_FILE_INFORMATION info;
            if (!GetFileInformationByHandle(h, out info)) return null;
            return info.VolumeSerialNumber.ToString("X8") + ":" +
                   info.FileIndexHigh.ToString("X8") + info.FileIndexLow.ToString("X8");
        } finally { CloseHandle(h); }
    }
}

public class DarkListView : ListView {
    public DarkListView() { this.DoubleBuffered = true; }
}

public class DarkMenuColors : ProfessionalColorTable {
    static Color Bg = Color.FromArgb(43, 45, 50);
    static Color Hi = Color.FromArgb(53, 116, 240);
    static Color Ln = Color.FromArgb(60, 63, 70);
    public override Color ToolStripDropDownBackground { get { return Bg; } }
    public override Color ImageMarginGradientBegin { get { return Bg; } }
    public override Color ImageMarginGradientMiddle { get { return Bg; } }
    public override Color ImageMarginGradientEnd { get { return Bg; } }
    public override Color MenuBorder { get { return Ln; } }
    public override Color MenuItemBorder { get { return Hi; } }
    public override Color MenuItemSelected { get { return Hi; } }
    public override Color SeparatorDark { get { return Ln; } }
    public override Color SeparatorLight { get { return Bg; } }
}
'@
} catch {}

$script:hasNative = [bool]('Native' -as [type])
function Dark-Title($h)  { if ($script:hasNative) { [Native]::DarkTitleBar($h) } }
function Dark-Scroll($h) { if ($script:hasNative) { [Native]::DarkScroll($h) } }
function Set-Cue($h, $t) { if ($script:hasNative) { [Native]::Cue($h, $t) } }
if ($script:hasNative) { [Native]::SetProcessDPIAware() | Out-Null; [Native]::AppId('zenagrai.AnalizatorDisc') }
[System.Windows.Forms.Application]::EnableVisualStyles()

$gr0 = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
$script:k = $gr0.DpiX / 96.0
$gr0.Dispose()
function Px([double]$v) { [int][Math]::Round($v * $script:k) }

# ---------------------------------------------------------------------
#  Палитра, шрифты, иконки
# ---------------------------------------------------------------------
function Rgb([int]$r, [int]$gfx, [int]$b) { [System.Drawing.Color]::FromArgb($r, $gfx, $b) }

$C = @{
    Bg          = Rgb 30 31 34
    Side        = Rgb 37 38 43
    Rail        = Rgb 32 33 37
    Line        = Rgb 48 50 56
    Hover       = Rgb 44 46 52
    Sel         = Rgb 55 58 66
    Track       = Rgb 52 54 61
    Field       = Rgb 43 45 50
    Text        = Rgb 222 224 228
    Sub         = Rgb 150 156 166
    Dim         = Rgb 100 105 114
    Accent      = Rgb 53 116 240
    AccentHover = Rgb 82 138 246
    Green       = Rgb 80 190 120
    Orange      = Rgb 232 165 64
    Red         = Rgb 232 90 90
    RedHover    = Rgb 240 112 112
    Folder      = Rgb 226 185 92
}

$F = @{
    Ui        = New-Object System.Drawing.Font('Segoe UI', 9.5)
    UiBold    = New-Object System.Drawing.Font('Segoe UI Semibold', 9.5)
    Small     = New-Object System.Drawing.Font('Segoe UI', 8.5)
    Crumb     = New-Object System.Drawing.Font('Segoe UI Semibold', 11)
    Title     = New-Object System.Drawing.Font('Segoe UI Semibold', 13)
    Empty     = New-Object System.Drawing.Font('Segoe UI Semibold', 12)
    Icon      = New-Object System.Drawing.Font('Segoe MDL2 Assets', 12)
    IconSmall = New-Object System.Drawing.Font('Segoe MDL2 Assets', 10)
    IconBig   = New-Object System.Drawing.Font('Segoe MDL2 Assets', 40)
}

function Glyph([int]$code) { [string][char]$code }
$G = @{
    Folder = Glyph 0xE8B7;  File    = Glyph 0xE8A5;  Bulb   = Glyph 0xE82F
    Clean  = Glyph 0xE74D;  Info    = Glyph 0xE946;  Up     = Glyph 0xE74A
    Open   = Glyph 0xE838;  AddDir  = Glyph 0xE8F4;  Reload = Glyph 0xE72C
    Drive  = Glyph 0xEDA2;  Search  = Glyph 0xE721;  Warn   = Glyph 0xE7BA
    Ok     = Glyph 0xE73E;  Panel   = Glyph 0xE8A0;  Save = Glyph 0xE74E
    Gear   = Glyph 0xE713
}

$TF_L = [System.Windows.Forms.TextFormatFlags]'Left, VerticalCenter, EndEllipsis, NoPrefix, SingleLine'
$TF_R = [System.Windows.Forms.TextFormatFlags]'Right, VerticalCenter, EndEllipsis, NoPrefix, SingleLine'
$TF_C = [System.Windows.Forms.TextFormatFlags]'HorizontalCenter, VerticalCenter, NoPrefix, SingleLine'

# ---------------------------------------------------------------------
#  Состояние
# ---------------------------------------------------------------------
$script:results      = @{}       # путь -> результаты сканирования
$script:extraFolders = New-Object System.Collections.Generic.List[string]
$script:sel          = 'C:\'     # выбранный диск/папка
$script:view         = 'folders' # folders | files | tips | treemap | duplicates
$script:treemapHits  = @()
$script:scanning     = $null
$script:cancel       = $false
$script:suppress     = $false
$script:hot          = $null
$script:sideHot      = -1
$userDir = $env:USERPROFILE

# ---------------------------------------------------------------------
#  Помощники
# ---------------------------------------------------------------------
function Fmt([double]$b) {
    if     ($b -ge 1GB) { '{0:N1} ГБ' -f ($b / 1GB) }
    elseif ($b -ge 1MB) { '{0:N0} МБ' -f ($b / 1MB) }
    elseif ($b -ge 1KB) { '{0:N0} КБ' -f ($b / 1KB) }
    else                { '{0:N0} Б'  -f $b }
}

function New-Dict([string]$valueType) {
    $d = New-Object "System.Collections.Generic.Dictionary[string,$valueType]" ([StringComparer]::OrdinalIgnoreCase)
    return ,$d    # запятая не даёт PowerShell превратить пустой словарь в $null
}

function Write-AppLog([string]$message, [string]$level = 'ERROR') {
    try {
        $dir = Join-Path $env:LOCALAPPDATA 'AnalizatorDisc\logs'
        if (-not (Test-Path -LiteralPath $dir)) { [void][IO.Directory]::CreateDirectory($dir) }
        $file = Join-Path $dir ('AnalizatorDisc-{0:yyyy-MM-dd}.log' -f (Get-Date))
        $line = '{0:yyyy-MM-dd HH:mm:ss.fff} [{1}] {2}{3}' -f (Get-Date), $level, $message, [Environment]::NewLine
        [IO.File]::AppendAllText($file, $line, (New-Object Text.UTF8Encoding($false)))
    } catch {}
}
function Show-Error($err) {
    $details = $err.Exception.Message + [Environment]::NewLine + 'Строка: ' + $err.InvocationInfo.ScriptLineNumber
    Write-AppLog ("UI error: " + $err.ToString() + [Environment]::NewLine + $details)
    Show-Message "$details" 'Что-то пошло не так' 'error'
}

function Open-InExplorer([string]$path, [switch]$Select) {
    if (-not $path) { return }
    if ($Select) { Start-Process explorer.exe -ArgumentList "/select,`"$path`"" }
    else         { Start-Process explorer.exe -ArgumentList "`"$path`"" }
}

function Pt([double]$x, [double]$y) { New-Object System.Drawing.Point([int]$x, [int]$y) }
function Sz([double]$w, [double]$h) { New-Object System.Drawing.Size([int]$w, [int]$h) }
function Rect([double]$x, [double]$y, [double]$w, [double]$h) { New-Object System.Drawing.Rectangle([int]$x, [int]$y, [int]$w, [int]$h) }

function DT($gfx, [string]$text, $font, $rect, $color, $flags) {
    [System.Windows.Forms.TextRenderer]::DrawText($gfx, $text, $font, $rect, $color, [System.Windows.Forms.TextFormatFlags]$flags)
}

function Fill-Round($gfx, $color, [double]$x, [double]$y, [double]$w, [double]$h, [double]$r) {
    if ($w -lt 1 -or $h -lt 1) { return }
    $r = [Math]::Min($r, [Math]::Min($w, $h) / 2)
    $d = 2 * $r
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    if ($d -lt 1) {
        $p.AddRectangle((New-Object System.Drawing.RectangleF($x, $y, $w, $h)))
    } else {
        $p.AddArc((New-Object System.Drawing.RectangleF($x, $y, $d, $d)), 180, 90)
        $p.AddArc((New-Object System.Drawing.RectangleF(($x + $w - $d), $y, $d, $d)), 270, 90)
        $p.AddArc((New-Object System.Drawing.RectangleF(($x + $w - $d), ($y + $h - $d), $d, $d)), 0, 90)
        $p.AddArc((New-Object System.Drawing.RectangleF($x, ($y + $h - $d), $d, $d)), 90, 90)
        $p.CloseFigure()
    }
    $old = $gfx.SmoothingMode
    $gfx.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $br = New-Object System.Drawing.SolidBrush($color)
    $gfx.FillPath($br, $p)
    $br.Dispose(); $p.Dispose()
    $gfx.SmoothingMode = $old
}

function Level-Color([double]$freeRatio) {
    if ($freeRatio -lt 0.10) { $C.Red } elseif ($freeRatio -lt 0.20) { $C.Orange } else { $C.Green }
}

$tips = New-Object System.Windows.Forms.ToolTip

# Иконка приложения: синий скруглённый квадрат с «бубликом» заполнения диска
function New-AppBitmap([int]$n) {
    $bmp = New-Object System.Drawing.Bitmap($n, $n)
    $gfx = [System.Drawing.Graphics]::FromImage($bmp)
    $gfx.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $gfx.Clear([System.Drawing.Color]::Transparent)
    $u = $n / 64.0
    Fill-Round $gfx $C.Accent (2 * $u) (2 * $u) (60 * $u) (60 * $u) (15 * $u)
    $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $soft  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(90, 255, 255, 255))
    $hole  = New-Object System.Drawing.SolidBrush($C.Accent)
    $gfx.FillEllipse($soft, [float](12 * $u), [float](12 * $u), [float](40 * $u), [float](40 * $u))
    $gfx.FillPie($white, [float](12 * $u), [float](12 * $u), [float](40 * $u), [float](40 * $u), [float]-90, [float]250)
    $gfx.FillEllipse($hole, [float](22 * $u), [float](22 * $u), [float](20 * $u), [float](20 * $u))
    $white.Dispose(); $soft.Dispose(); $hole.Dispose(); $gfx.Dispose()
    $bmp
}

# .ico из нескольких PNG-размеров: для .exe-запускатора и ярлыков
function Save-AppIco([string]$path) {
    $sizes = @(16, 24, 32, 48, 64, 256)
    $pngs = foreach ($n in $sizes) {
        $bm = New-AppBitmap $n
        $ms = New-Object IO.MemoryStream
        $bm.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bm.Dispose()
        ,$ms.ToArray()
    }
    $fs = [IO.File]::Create($path)
    $bw = New-Object IO.BinaryWriter($fs)
    $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($j = 0; $j -lt $sizes.Count; $j++) {
        $dim = if ($sizes[$j] -ge 256) { 0 } else { $sizes[$j] }
        $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([uint16]1); $bw.Write([uint16]32)
        $bw.Write([uint32]$pngs[$j].Length); $bw.Write([uint32]$offset)
        $offset += $pngs[$j].Length
    }
    foreach ($png in $pngs) { $bw.Write([byte[]]$png) }
    $bw.Close()
}

$AppBitmap = New-AppBitmap 64
$AppIcon = [System.Drawing.Icon]::FromHandle($AppBitmap.GetHicon())

function New-IconButton($parent, [string]$glyph, [string]$tip, [int]$size = 34) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $glyph
    $l.Font = $F.Icon
    $l.ForeColor = $C.Sub
    $l.BackColor = $parent.BackColor
    $l.TextAlign = 'MiddleCenter'
    $l.Size = Sz (Px $size) (Px $size)
    $l.Cursor = [System.Windows.Forms.Cursors]::Hand
    $l.Tag = $parent.BackColor
    $l.add_MouseEnter({ if ($this.AccessibleDescription -ne 'off') { $this.BackColor = $C.Hover; $this.ForeColor = $C.Text } })
    $l.add_MouseLeave({ $this.BackColor = $this.Tag; $this.ForeColor = if ($this.AccessibleDescription -eq 'off') { $C.Line } else { $C.Sub } })
    $tips.SetToolTip($l, $tip)
    $parent.Controls.Add($l)
    $l
}

function Set-Icon($ico, [bool]$on) {
    $ico.AccessibleDescription = if ($on) { '' } else { 'off' }
    $ico.ForeColor = if ($on) { $C.Sub } else { $C.Line }
    $ico.BackColor = $ico.Tag
    $ico.Cursor = if ($on) { [System.Windows.Forms.Cursors]::Hand } else { [System.Windows.Forms.Cursors]::Default }
}
function Icon-On($ico) { $ico.AccessibleDescription -ne 'off' }

# Кнопка со скруглёнными углами: рисуем её сами, с подсветкой при наведении и нажатии
function Set-RoundStyle($btn, $back, $hover) {
    $btn.FlatStyle = 'Flat'
    $btn.FlatAppearance.BorderSize = 0
    $btn.FlatAppearance.MouseOverBackColor = $back
    $btn.FlatAppearance.MouseDownBackColor = $back
    $btn.BackColor = $back
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btn.Tag = @{ Back = $back; Hover = $hover; Hot = $false; Down = $false }
    $btn.add_MouseEnter({ $this.Tag.Hot = $true;  $this.Invalidate() })
    $btn.add_MouseLeave({ $this.Tag.Hot = $false; $this.Tag.Down = $false; $this.Invalidate() })
    $btn.add_MouseDown({ $this.Tag.Down = $true;  $this.Invalidate() })
    $btn.add_MouseUp({   $this.Tag.Down = $false; $this.Invalidate() })
    $btn.add_Paint({
        param($sender, $ev)
        $st = $sender.Tag
        $gr = $ev.Graphics
        $gr.Clear($sender.Parent.BackColor)
        $col = if (-not $sender.Enabled) { $C.Track } elseif ($st.Hot) { $st.Hover } else { $st.Back }
        $d = if ($st.Down) { 1 } else { 0 }
        Fill-Round $gr $col $d $d ($sender.Width - 1 - 2 * $d) ($sender.Height - 1 - 2 * $d) (Px 8)
        $fore = if ($sender.Enabled) { $sender.ForeColor } else { $C.Dim }
        DT $gr $sender.Text $sender.Font (Rect 0 $d $sender.Width $sender.Height) $fore $TF_C
    })
}

# Сменить цвета круглой кнопки (например, «Сканировать» → красная «Остановить»)
function Set-RoundColors($btn, $back, $hover) {
    $btn.Tag.Back = $back; $btn.Tag.Hover = $hover
    $btn.BackColor = $back
    $btn.Invalidate()
}

function New-Line($parent, [string]$dock) {
    $p = New-Object System.Windows.Forms.Panel
    $p.BackColor = $C.Line
    $p.Dock = $dock
    if ($dock -eq 'Left' -or $dock -eq 'Right') { $p.Width = 1 } else { $p.Height = 1 }
    $parent.Controls.Add($p)
    $p
}

# ---------------------------------------------------------------------
#  Тёмная таблица
# ---------------------------------------------------------------------
function Draw-Cell($lv, $e) {
    $gfx = $e.Graphics; $item = $e.Item; $d = $item.Tag; $col = $e.ColumnIndex
    $b = $e.Bounds
    if ($col -eq 0) { $b = Rect $b.X $b.Y $lv.Columns[0].Width $b.Height }

    $bg = if ($item.Selected) { $C.Sel } elseif ($script:hot -eq $item) { $C.Hover } else { $C.Bg }
    $br = New-Object System.Drawing.SolidBrush($bg); $gfx.FillRectangle($br, $b); $br.Dispose()

    $pad = Px 10
    $kind = $lv.Tag[$col]
    switch ($kind) {
        'icon' {
            DT $gfx $d.Glyph $F.Icon (Rect ($b.X + $pad) $b.Y (Px 22) $b.Height) $d.GlyphColor $TF_C
            $tc = if ($d.NameColor) { $d.NameColor } else { $C.Text }
            DT $gfx $item.Text $F.Ui (Rect ($b.X + $pad + (Px 32)) $b.Y ($b.Width - $pad - (Px 36)) $b.Height) $tc $TF_L
        }
        'bar' {
            $h = Px 6
            $x = $b.X + $pad; $w = $b.Width - 2 * $pad; $y = $b.Y + ($b.Height - $h) / 2
            Fill-Round $gfx $C.Track $x $y $w $h ($h / 2)
            if ($d.Frac -gt 0) { Fill-Round $gfx $d.BarColor $x $y ([Math]::Max($w * $d.Frac, $h)) $h ($h / 2) }
        }
        default {
            $color = if ($kind -eq 'size') { $C.Text } else { $C.Sub }
            $flags = if ($lv.Columns[$col].TextAlign -eq 'Right') { $TF_R } else { $TF_L }
            DT $gfx $e.SubItem.Text $F.Ui (Rect ($b.X + $pad) $b.Y ($b.Width - 2 * $pad) $b.Height) $color $flags
        }
    }
}

function Fit-LastColumn($lv) {
    $n = $lv.Columns.Count
    if ($n -lt 2) { return }
    $used = 0
    for ($i = 0; $i -lt $n - 1; $i++) { $used += $lv.Columns[$i].Width }
    $lv.Columns[$n - 1].Width = [Math]::Max((Px 80), $lv.ClientSize.Width - $used - 2)
}

function New-DarkList([object[]]$cols) {
    $lv = if ($script:hasNative) { New-Object DarkListView } else { New-Object System.Windows.Forms.ListView }
    $lv.View = 'Details'
    $lv.FullRowSelect = $true
    $lv.HideSelection = $false
    $lv.MultiSelect = $false
    $lv.BorderStyle = 'None'
    $lv.BackColor = $C.Bg
    $lv.ForeColor = $C.Text
    $lv.Font = $F.Ui
    $lv.Dock = 'Fill'
    $lv.OwnerDraw = $true
    $lv.HeaderStyle = 'Nonclickable'
    $il = New-Object System.Windows.Forms.ImageList
    $il.ImageSize = Sz 1 (Px 36)
    $lv.SmallImageList = $il

    $kinds = @()
    foreach ($cx in $cols) {
        $h = $lv.Columns.Add($cx[0], (Px $cx[1]))
        if ($cx[2] -eq 'R') { $h.TextAlign = 'Right' }
        $kinds += $cx[3]
    }
    $lv.Tag = $kinds

    $lv.add_DrawColumnHeader({
        param($sv, $e)
        $br = New-Object System.Drawing.SolidBrush($C.Bg); $e.Graphics.FillRectangle($br, $e.Bounds); $br.Dispose()
        $br = New-Object System.Drawing.SolidBrush($C.Line)
        $e.Graphics.FillRectangle($br, $e.Bounds.X, $e.Bounds.Bottom - 1, $e.Bounds.Width, 1); $br.Dispose()
        $flags = if ($e.Header.TextAlign -eq 'Right') { $TF_R } else { $TF_L }
        $pad = Px 10
        $x = $e.Bounds.X + $pad
        if ($e.ColumnIndex -eq 0 -and $sv.Tag[0] -eq 'icon') { $x += Px 32 }
        DT $e.Graphics $e.Header.Text $F.Small (Rect $x $e.Bounds.Y ($e.Bounds.Right - $x - $pad) $e.Bounds.Height) $C.Dim $flags
    })
    $lv.add_DrawItem({ param($sv, $e) $e.DrawDefault = $false })
    $lv.add_DrawSubItem({ param($sv, $e) Draw-Cell $sv $e })
    $lv.add_MouseMove({
        $it = $this.GetItemAt($_.X, $_.Y)
        if ($it -ne $script:hot) {
            $old = $script:hot
            $script:hot = $it
            if ($old -and $old.ListView) { $old.ListView.Invalidate($old.Bounds) }
            if ($it) { $this.Invalidate($it.Bounds) }
        }
    })
    $lv.add_MouseLeave({
        $old = $script:hot; $script:hot = $null
        if ($old -and $old.ListView) { $old.ListView.Invalidate($old.Bounds) }
    })
    $lv.add_SelectedIndexChanged({ $this.Invalidate() })
    $lv.add_Resize({ Fit-LastColumn $this })
    $lv.add_HandleCreated({ Dark-Scroll $this.Handle })
    $lv
}

# ---------------------------------------------------------------------
#  Окно
# ---------------------------------------------------------------------
$form = New-Object System.Windows.Forms.Form
$form.Text = 'Анализатор диска'
$form.Font = $F.Ui
$form.BackColor = $C.Bg
$form.ForeColor = $C.Text
$form.Size = Sz (Px 1200) (Px 740)
$form.MinimumSize = Sz (Px 900) (Px 520)
$form.StartPosition = 'CenterScreen'
$form.KeyPreview = $true
if ($AppIcon) { $form.Icon = $AppIcon }
$form.add_HandleCreated({ Dark-Title $this.Handle })

# ===== Основная область (добавляется первой — занимает остаток) =====
$main = New-Object System.Windows.Forms.Panel
$main.Dock = 'Fill'
$main.BackColor = $C.Bg
$form.Controls.Add($main)

# --- Контент ---
$content = New-Object System.Windows.Forms.Panel
$content.Dock = 'Fill'
$content.BackColor = $C.Bg
$content.Padding = New-Object System.Windows.Forms.Padding((Px 8), (Px 4), (Px 8), 0)
$main.Controls.Add($content)

$lvFolders = New-DarkList @(
    @('Имя', 380, 'L', 'icon'), @('Размер', 100, 'R', 'size'), @('Доля', 240, 'L', 'bar'),
    @('%', 70, 'R', 'dim'), @('Файлов / дата', 120, 'R', 'dim'))
$lvFiles = New-DarkList @(
    @('Файл', 340, 'L', 'icon'), @('Размер', 100, 'R', 'size'), @('Изменён', 110, 'L', 'dim'),
    @('Папка', 300, 'L', 'dim'))
$lvTips = New-DarkList @(
    @('Что это', 330, 'L', 'icon'), @('Размер', 100, 'R', 'size'), @('Что с этим делать', 500, 'L', 'dim'))
$lvDuplicates = New-DarkList @(
    @('Файл (путь)', 420, 'L', 'icon'), @('Размер', 110, 'R', 'size'),
    @('Копий', 70, 'R', 'dim'), @('Можно освободить', 150, 'R', 'size'))
$duplicatesPanel = New-Object System.Windows.Forms.Panel
$duplicatesPanel.Dock = 'Fill'; $duplicatesPanel.BackColor = $C.Bg
$duplicatesHead = New-Object System.Windows.Forms.Panel
$duplicatesHead.Dock = 'Top'; $duplicatesHead.Height = Px 54; $duplicatesHead.BackColor = $C.Bg
$lblDuplicatesStatus = New-Object System.Windows.Forms.Label
$lblDuplicatesStatus.AutoSize = $false; $lblDuplicatesStatus.ForeColor = $C.Sub
$lblDuplicatesStatus.Font = $F.Small; $lblDuplicatesStatus.Location = Pt (Px 10) (Px 17)
$lblDuplicatesStatus.Size = Sz (Px 420) (Px 24)
$duplicatesHead.Controls.Add($lblDuplicatesStatus)
$btnFindDuplicates = New-FlatButton 'Найти дубликаты' $C.Accent $C.AccentHover ([System.Drawing.Color]::White)
$btnFindDuplicates.Size = Sz (Px 190) (Px 34)
$btnFindDuplicates.Location = Pt (Px 440) (Px 9)
$duplicatesHead.Controls.Add($btnFindDuplicates)
$duplicatesHead.add_Resize({ $btnFindDuplicates.Location = Pt ($duplicatesHead.ClientSize.Width - $btnFindDuplicates.Width - (Px 10)) (Px 9) })
$duplicatesPanel.Controls.Add($lvDuplicates)
$duplicatesPanel.Controls.Add($duplicatesHead)
$btnFindDuplicates.add_Click({
    if ($script:scanning) { return }
    $script:view = 'duplicates'
    Start-Scan $script:sel -FindDuplicates
})

$treemapPanel = New-Object System.Windows.Forms.Panel
$treemapPanel.Dock = 'Fill'
$treemapPanel.BackColor = $C.Bg
$treemapPanel.add_Paint({ Paint-Treemap $_.Graphics })
$treemapPanel.add_MouseDown({
    foreach ($hit in $script:treemapHits) {
        if ($hit.Rect.Contains($_.Location) -and $hit.Path) {
            $txtSearch.Text = ''
            $script:view = 'folders'
            Show-Folder $hit.Path
            Refresh-Main
            break
        }
    }
})
$treemapPanel.add_Resize({ $this.Invalidate() })

$tipsPanel = New-Object System.Windows.Forms.Panel
$tipsPanel.Dock = 'Fill'; $tipsPanel.BackColor = $C.Bg
$tipsPanel.Controls.Add($lvTips)
$tipsHead = New-Object System.Windows.Forms.Panel
$tipsHead.Dock = 'Top'; $tipsHead.Height = Px 52; $tipsHead.BackColor = $C.Bg
$tipsPanel.Controls.Add($tipsHead)
$lblTipsHint = New-Object System.Windows.Forms.Label
$lblTipsHint.AutoSize = $true
$lblTipsHint.ForeColor = $C.Sub
$lblTipsHint.Text = 'Системный мусор безопаснее всего удалять через стандартную «Очистку диска» Windows.'
$lblTipsHint.Location = Pt (Px 10) (Px 17)
$tipsHead.Controls.Add($lblTipsHint)
$btnCleanmgr = New-Object System.Windows.Forms.Button
Set-RoundStyle $btnCleanmgr $C.Field $C.Hover
$btnCleanmgr.ForeColor = $C.Text
$btnCleanmgr.Text = 'Открыть «Очистку диска»'
$btnCleanmgr.Size = Sz (Px 210) (Px 34)
$tipsHead.Controls.Add($btnCleanmgr)
$tipsHead.add_Resize({ $btnCleanmgr.Location = Pt ($tipsHead.ClientSize.Width - $btnCleanmgr.Width - (Px 10)) (Px 10) })

# --- Заглушка по центру (пусто / идёт сканирование) ---
$emPanel = New-Object System.Windows.Forms.Panel
$emPanel.Dock = 'Fill'; $emPanel.BackColor = $C.Bg
$emIcon  = New-Object System.Windows.Forms.Label
$emTitle = New-Object System.Windows.Forms.Label
$emL1    = New-Object System.Windows.Forms.Label
$emL2    = New-Object System.Windows.Forms.Label
$emIcon.Font = $F.IconBig;  $emIcon.ForeColor = $C.Dim
$emTitle.Font = $F.Empty;   $emTitle.ForeColor = $C.Sub
$emL1.Font = $F.Small;      $emL1.ForeColor = $C.Dim
$emL2.Font = $F.Small;      $emL2.ForeColor = $C.Dim
foreach ($l in @($emIcon, $emTitle, $emL1, $emL2)) {
    $l.AutoSize = $true; $l.BackColor = $C.Bg; $l.TextAlign = 'MiddleCenter'
    $emPanel.Controls.Add($l)
}

function Center-Empty {
    $maxW = [Math]::Max((Px 200), $emPanel.ClientSize.Width - (Px 60))
    foreach ($l in @($emL1, $emL2)) { $l.MaximumSize = Sz $maxW 0 }
    $gap = Px 8
    $labels = @($emIcon, $emTitle, $emL1, $emL2) | Where-Object { $_.Text }
    $total = 0
    foreach ($l in $labels) { $total += $l.Height + $gap }
    $y = [int](($emPanel.ClientSize.Height - $total) / 2) - (Px 20)
    foreach ($l in @($emIcon, $emTitle, $emL1, $emL2)) {
        if (-not $l.Text) { $l.Visible = $false; continue }
        $l.Visible = $true
        $l.Location = Pt (($emPanel.ClientSize.Width - $l.Width) / 2) $y
        $y += $l.Height + $gap
    }
}
$emPanel.add_Resize({ Center-Empty })

function Set-Empty([string]$glyph, [string]$title, [string]$l1, [string]$l2) {
    $emIcon.Text = $glyph; $emTitle.Text = $title; $emL1.Text = $l1; $emL2.Text = $l2
    Center-Empty
}

$content.Controls.AddRange(@($lvFolders, $lvFiles, $tipsPanel, $treemapPanel, $duplicatesPanel, $emPanel))

# --- Верхняя панель ---
$topbar = New-Object System.Windows.Forms.Panel
$topbar.Dock = 'Top'; $topbar.Height = Px 60; $topbar.BackColor = $C.Bg
New-Line $topbar 'Bottom' | Out-Null
$main.Controls.Add($topbar)

$lblCrumb = New-Object System.Windows.Forms.Label
$lblCrumb.Font = $F.Crumb; $lblCrumb.ForeColor = $C.Text
$lblCrumb.AutoSize = $false; $lblCrumb.AutoEllipsis = $true
$lblCrumb.Location = Pt (Px 18) (Px 9); $lblCrumb.Height = Px 24
$lblCrumbSub = New-Object System.Windows.Forms.Label
$lblCrumbSub.Font = $F.Small; $lblCrumbSub.ForeColor = $C.Sub
$lblCrumbSub.AutoSize = $false; $lblCrumbSub.AutoEllipsis = $true
$lblCrumbSub.Location = Pt (Px 18) (Px 33); $lblCrumbSub.Height = Px 18
$topbar.Controls.AddRange(@($lblCrumb, $lblCrumbSub))

$search = New-Object System.Windows.Forms.Panel
$search.Size = Sz (Px 230) (Px 34); $search.BackColor = $C.Bg
$search.add_Paint({ Fill-Round $_.Graphics $C.Field 0 0 ($this.Width - 1) ($this.Height - 1) (Px 8) })
$searchIcon = New-Object System.Windows.Forms.Label
$searchIcon.Text = $G.Search; $searchIcon.Font = $F.IconSmall; $searchIcon.ForeColor = $C.Dim
$searchIcon.BackColor = $C.Field; $searchIcon.TextAlign = 'MiddleCenter'
$searchIcon.Size = Sz (Px 22) (Px 22); $searchIcon.Location = Pt (Px 8) (Px 6)
$txtSearch = New-Object System.Windows.Forms.TextBox
$txtSearch.BorderStyle = 'None'; $txtSearch.BackColor = $C.Field; $txtSearch.ForeColor = $C.Text
$txtSearch.Font = $F.Ui
$txtSearch.Width = (Px 230) - (Px 44)
$txtSearch.Location = Pt (Px 34) (((Px 34) - $txtSearch.Height) / 2)
$txtSearch.add_HandleCreated({ Set-Cue $this.Handle 'Поиск  (Ctrl+F)' })
$search.Controls.AddRange(@($searchIcon, $txtSearch))
$search.add_Click({ $txtSearch.Focus() | Out-Null })
$topbar.Controls.Add($search)

$icoUp      = New-IconButton $topbar $G.Up   'Вверх  (Backspace)'
$icoExplore = New-IconButton $topbar $G.Open 'Открыть в проводнике'
$icoReport  = New-IconButton $topbar $G.Save 'Сохранить отчёт на рабочий стол  (Ctrl+S)'

$btnScan = New-Object System.Windows.Forms.Button
Set-RoundStyle $btnScan $C.Accent $C.AccentHover
$btnScan.ForeColor = [System.Drawing.Color]::White
$btnScan.Font = $F.UiBold
$btnScan.Text = 'Сканировать'
$btnScan.Size = Sz (Px 136) (Px 34)
$topbar.Controls.Add($btnScan)

function Layout-Topbar {
    $w = $topbar.ClientSize.Width; $h = $topbar.ClientSize.Height
    $x = $w - (Px 18) - $btnScan.Width
    $btnScan.Location = Pt $x (($h - $btnScan.Height) / 2)
    $x -= (Px 12) + $icoReport.Width
    $icoReport.Location = Pt $x (($h - $icoReport.Height) / 2)
    $x -= (Px 4) + $icoExplore.Width
    $icoExplore.Location = Pt $x (($h - $icoExplore.Height) / 2)
    $x -= (Px 4) + $icoUp.Width
    $icoUp.Location = Pt $x (($h - $icoUp.Height) / 2)
    $x -= (Px 12) + $search.Width
    $search.Location = Pt $x (($h - $search.Height) / 2)
    $cw = [Math]::Max((Px 100), $x - (Px 36))
    $lblCrumb.Width = $cw; $lblCrumbSub.Width = $cw
}
$topbar.add_Resize({ Layout-Topbar })

# --- Строка состояния ---
$statusBar = New-Object System.Windows.Forms.Panel
$statusBar.Dock = 'Bottom'; $statusBar.Height = Px 30; $statusBar.BackColor = $C.Bg
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Dock = 'Fill'; $lblStatus.AutoEllipsis = $true
$lblStatus.Font = $F.Small; $lblStatus.ForeColor = $C.Dim; $lblStatus.TextAlign = 'MiddleLeft'
$lblStatus.Padding = New-Object System.Windows.Forms.Padding((Px 16), 0, (Px 16), 0)
$lblStatus.Text = 'Программа только показывает, что занимает место. Ничего не удаляет.'
$statusBar.Controls.Add($lblStatus)
New-Line $statusBar 'Top' | Out-Null
$main.Controls.Add($statusBar)

# ===== Разделитель + боковая панель =====
$sideLine = New-Line $form 'Left'

$side = New-Object System.Windows.Forms.Panel
$side.Dock = 'Left'; $side.Width = Px 290; $side.BackColor = $C.Side
$form.Controls.Add($side)

$lb = New-Object System.Windows.Forms.ListBox
$lb.Dock = 'Fill'
$lb.BorderStyle = 'None'
$lb.BackColor = $C.Side
$lb.ForeColor = $C.Text
$lb.DrawMode = 'OwnerDrawFixed'
$lb.ItemHeight = Px 62
$lb.IntegralHeight = $false
$lb.add_HandleCreated({ Dark-Scroll $this.Handle })
$side.Controls.Add($lb)

$sideFoot = New-Object System.Windows.Forms.Panel
$sideFoot.Dock = 'Bottom'; $sideFoot.Height = Px 30; $sideFoot.BackColor = $C.Side
$lblCount = New-Object System.Windows.Forms.Label
$lblCount.Font = $F.Small; $lblCount.ForeColor = $C.Dim; $lblCount.AutoSize = $true
$lblCount.Location = Pt (Px 16) (Px 8)
$lblHint = New-Object System.Windows.Forms.Label
$lblHint.Font = $F.Small; $lblHint.ForeColor = $C.Dim; $lblHint.AutoSize = $true
$lblHint.Text = 'Ctrl+B: панель'
$sideFoot.Controls.AddRange(@($lblCount, $lblHint))
$sideFoot.add_Resize({ $lblHint.Location = Pt ($sideFoot.ClientSize.Width - $lblHint.Width - (Px 14)) (Px 8) })
New-Line $sideFoot 'Top' | Out-Null
$side.Controls.Add($sideFoot)

$sideHead = New-Object System.Windows.Forms.Panel
$sideHead.Dock = 'Top'; $sideHead.Height = Px 58; $sideHead.BackColor = $C.Side
$lblSideTitle = New-Object System.Windows.Forms.Label
$lblSideTitle.Text = 'Диски'; $lblSideTitle.Font = $F.Title; $lblSideTitle.ForeColor = $C.Text
$lblSideTitle.AutoSize = $true; $lblSideTitle.Location = Pt (Px 16) (Px 15)
$sideHead.Controls.Add($lblSideTitle)
$icoAddDir = New-IconButton $sideHead $G.AddDir 'Добавить папку для анализа' 30
$icoReload = New-IconButton $sideHead $G.Reload 'Обновить список дисков' 30
$icoAddDir.Location = Pt ((Px 290) - (Px 80)) (Px 14)
$icoReload.Location = Pt ((Px 290) - (Px 44)) (Px 14)
$side.Controls.Add($sideHead)

# ===== Разделитель + рейка с иконками (слева) =====
$railLine = New-Line $form 'Left'

$rail = New-Object System.Windows.Forms.Panel
$rail.Dock = 'Left'; $rail.Width = Px 52; $rail.BackColor = $C.Rail
$form.Controls.Add($rail)

$railBottom = New-Object System.Windows.Forms.Panel
$railBottom.Dock = 'Bottom'; $railBottom.Height = Px 148; $railBottom.BackColor = $C.Rail
$rail.Controls.Add($railBottom)

$railIndicator = New-Object System.Windows.Forms.Panel
$railIndicator.BackColor = $C.Accent
$railIndicator.Size = Sz (Px 3) (Px 22)
$rail.Controls.Add($railIndicator)

$railIcons = [ordered]@{}
$i = 0
foreach ($v in @(
        @('folders', $G.Folder, 'Папки'),
        @('files',   $G.File,   'Большие файлы'),
        @('tips',    $G.Bulb,   'Советы по очистке'),
        @('treemap', $G.Panel, 'Карта диска'),
        @('duplicates', $G.Search, 'Поиск дубликатов'))) {
    $ico = New-IconButton $rail $v[1] $v[2] 40
    $ico.Location = Pt (Px 6) ((Px 12) + $i * (Px 48))
    $ico.Name = $v[0]
    $ico.add_Click({ $script:view = $this.Name; Safe { Refresh-Main } })
    $ico.add_MouseLeave({ Update-Rail })
    $railIcons[$v[0]] = $ico
    $i++
}
$icoClean = New-IconButton $railBottom $G.Clean 'Открыть «Очистку диска» Windows' 40
$icoClean.Location = Pt (Px 6) (Px 4)
$icoInfo = New-IconButton $railBottom $G.Info 'О программе' 40
$icoInfo.Location = Pt (Px 6) (Px 52)
$icoSettings = New-IconButton $railBottom $G.Gear 'Настройки и обновления' 40
$icoSettings.Location = Pt (Px 6) (Px 100)

function Update-Rail {
    foreach ($key in $railIcons.Keys) {
        $ico = $railIcons[$key]
        if ($key -eq $script:view) {
            $ico.ForeColor = $C.Text
            $railIndicator.Location = Pt 0 ($ico.Top + ($ico.Height - $railIndicator.Height) / 2)
        } elseif ($ico.BackColor -ne $C.Hover) {
            $ico.ForeColor = $C.Sub
        }
    }
}

# --- Контекстное меню ---
$menu = New-Object System.Windows.Forms.ContextMenuStrip
try { $menu.Renderer = New-Object System.Windows.Forms.ToolStripProfessionalRenderer((New-Object DarkMenuColors)) } catch {}
$menu.BackColor = $C.Field
$miOpen = $menu.Items.Add('Открыть в проводнике')
$miCopy = $menu.Items.Add('Копировать путь')
foreach ($mi in @($miOpen, $miCopy)) { $mi.ForeColor = $C.Text }
$lvFolders.ContextMenuStrip = $menu
$lvFiles.ContextMenuStrip = $menu

# ---------------------------------------------------------------------
#  Боковая панель: диски и папки
# ---------------------------------------------------------------------
function Build-Targets {
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($d in [IO.DriveInfo]::GetDrives()) {
        if (-not $d.IsReady -or ($d.DriveType -ne 'Fixed' -and $d.DriveType -ne 'Removable')) { continue }
        $label = if ($d.VolumeLabel) { $d.VolumeLabel } else { 'Локальный диск' }
        $free = $d.TotalFreeSpace / [double]$d.TotalSize
        $list.Add([pscustomobject]@{
            Path = $d.Name; IsFolder = $false
            Title = ('{0}   {1}' -f $d.Name.TrimEnd('\'), $label)
            Sub   = ('свободно {0} из {1}' -f (Fmt $d.TotalFreeSpace), (Fmt $d.TotalSize))
            Right = (Fmt $d.TotalFreeSpace); RightColor = (Level-Color $free)
            Frac  = (1 - $free); BarColor = (Level-Color $free)
        })
    }
    foreach ($p in $script:extraFolders) {
        $name = [IO.Path]::GetFileName($p.TrimEnd('\')); if (-not $name) { $name = $p }
        $right = if ($script:results.ContainsKey($p)) { Fmt $script:results[$p].Total[$script:results[$p].Root] } else { '' }
        $list.Add([pscustomobject]@{
            Path = $p; IsFolder = $true; Title = $name; Sub = $p
            Right = $right; RightColor = $C.Sub; Frac = -1; BarColor = $C.Accent
        })
    }
    return ,$list
}

function Refresh-Sidebar {
    $script:suppress = $true
    $items = Build-Targets
    $lb.BeginUpdate()
    $lb.Items.Clear()
    foreach ($it in $items) { [void]$lb.Items.Add($it) }
    $lb.EndUpdate()
    $idx = -1
    for ($j = 0; $j -lt $items.Count; $j++) { if ($items[$j].Path -eq $script:sel) { $idx = $j; break } }
    if ($idx -lt 0 -and $items.Count) { $idx = 0; $script:sel = $items[0].Path }
    $lb.SelectedIndex = $idx
    $script:suppress = $false
    $nd = @($items | Where-Object { -not $_.IsFolder }).Count
    $nf = $items.Count - $nd
    $lblCount.Text = if ($nf) { "Дисков: $nd  ·  папок: $nf" } else { "Дисков: $nd" }
    $sideFoot.PerformLayout()
}

$lb.add_DrawItem({
    param($sv, $e)
    if ($e.Index -lt 0 -or $e.Index -ge $sv.Items.Count) { return }
    $gfx = $e.Graphics; $b = $e.Bounds; $it = $sv.Items[$e.Index]
    $br = New-Object System.Drawing.SolidBrush($C.Side); $gfx.FillRectangle($br, $b); $br.Dispose()

    $selected = ($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0
    if ($selected) { Fill-Round $gfx $C.Sel ($b.X + (Px 8)) ($b.Y + (Px 3)) ($b.Width - (Px 16)) ($b.Height - (Px 6)) (Px 6) }
    elseif ($script:sideHot -eq $e.Index) { Fill-Round $gfx $C.Hover ($b.X + (Px 8)) ($b.Y + (Px 3)) ($b.Width - (Px 16)) ($b.Height - (Px 6)) (Px 6) }

    # кружок состояния: пустой — не сканирован, зелёный — готово, синий — сканируется
    $dot = Px 8; $dx = $b.X + (Px 20); $dy = $b.Y + (Px 15)
    $gfx.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    if ($script:scanning -eq $it.Path) {
        $br = New-Object System.Drawing.SolidBrush($C.Accent); $gfx.FillEllipse($br, $dx, $dy, $dot, $dot); $br.Dispose()
    } elseif ($script:results.ContainsKey($it.Path)) {
        $br = New-Object System.Drawing.SolidBrush($C.Green); $gfx.FillEllipse($br, $dx, $dy, $dot, $dot); $br.Dispose()
    } else {
        $pen = New-Object System.Drawing.Pen($C.Dim, [float](Px 1.5)); $gfx.DrawEllipse($pen, $dx, $dy, $dot, $dot); $pen.Dispose()
    }

    $x = $b.X + (Px 38); $rw = Px 70
    $titleFont = if ($selected) { $F.UiBold } else { $F.Ui }
    DT $gfx $it.Title $titleFont (Rect $x ($b.Y + (Px 6)) ($b.Right - $x - $rw - (Px 18)) (Px 22)) $C.Text $TF_L
    DT $gfx $it.Right $F.Small (Rect ($b.Right - $rw - (Px 18)) ($b.Y + (Px 6)) $rw (Px 22)) $it.RightColor $TF_R
    DT $gfx $it.Sub $F.Small (Rect $x ($b.Y + (Px 27)) ($b.Right - $x - (Px 18)) (Px 18)) $C.Sub $TF_L
    if ($it.Frac -ge 0) {
        $bw = $b.Right - $x - (Px 18); $bh = Px 4; $by = $b.Y + (Px 48)
        Fill-Round $gfx $C.Track $x $by $bw $bh ($bh / 2)
        Fill-Round $gfx $it.BarColor $x $by ([Math]::Max($bw * $it.Frac, $bh)) $bh ($bh / 2)
    }
})
$lb.add_MouseMove({
    $idx = $this.IndexFromPoint($_.Location)
    if ($idx -ne $script:sideHot) { $script:sideHot = $idx; $this.Invalidate() }
})
$lb.add_MouseLeave({ $script:sideHot = -1; $this.Invalidate() })

# ---------------------------------------------------------------------
#  Сканирование
# ---------------------------------------------------------------------
function Set-Busy([bool]$b) {
    if ($b) {
        $btnScan.Text = 'Остановить'
        Set-RoundColors $btnScan $C.Red $C.RedHover
    } else {
        $btnScan.Text = 'Сканировать'
        Set-RoundColors $btnScan $C.Accent $C.AccentHover
        $script:scanning = $null
    }
    Set-Icon $icoAddDir (-not $b); Set-Icon $icoReload (-not $b)
    $form.Cursor = if ($b) { [System.Windows.Forms.Cursors]::AppStarting } else { [System.Windows.Forms.Cursors]::Default }
}

# Рабочий код выполняется в отдельном Runspace и не обращается к WinForms.
$script:scanWorker = {
    param([string]$root, [hashtable]$state, [bool]$findDuplicates)
    $ErrorActionPreference = 'Stop'
    function New-ScanDict([string]$type) {
        New-Object "System.Collections.Generic.Dictionary[string,$type]" ([StringComparer]::OrdinalIgnoreCase)
    }
    try {
        $own = New-ScanDict 'long'
        $total = New-ScanDict 'long'
        $files = New-ScanDict 'long'
        $parentOf = New-ScanDict 'string'
        $children = New-ScanDict 'object'
        $order = New-Object System.Collections.Generic.List[string]
        $big = New-Object System.Collections.Generic.List[object]
        $dupeCandidates = New-Object 'System.Collections.Generic.Dictionary[long,System.Collections.Generic.List[string]]'
        $seenFileIds = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        $hardLinksSkipped = 0L
        $stack = New-Object System.Collections.Generic.Stack[string]
        $stack.Push($root)
        $nFiles = 0L; $scanned = 0L; $denied = 0
        $sw = [Diagnostics.Stopwatch]::StartNew()
        while ($stack.Count -gt 0) {
            if ($state.Cancel) { break }
            $path = $stack.Pop()
            $order.Add($path)
            $sum = 0L; $cnt = 0L; $enumerated = 0L
            $kids = New-Object System.Collections.Generic.List[string]
            try {
                foreach ($item in ([IO.DirectoryInfo]$path).EnumerateFileSystemInfos()) {
                    $enumerated++
                    if ($state.Cancel) { break }
                    $attr = $item.Attributes
                    if ($attr -band [IO.FileAttributes]::Directory) {
                        if ($attr -band [IO.FileAttributes]::ReparsePoint) { continue }
                        $kids.Add($item.FullName)
                        $parentOf[$item.FullName] = $path
                        $stack.Push($item.FullName)
                    }
                    else {
                        if (([int]$attr -band 0x00401000) -ne 0) { continue }
                        $len = $item.Length
                        $cnt++
                        if ('Native' -as [type]) {
                            $fileId = [Native]::FileId($item.FullName)
                            if ($fileId -and -not $seenFileIds.Add($fileId)) {
                                $hardLinksSkipped++
                                continue
                            }
                        }
                        $sum += $len
                        if ($findDuplicates -and $len -ge 1MB) {
                            if (-not $dupeCandidates.ContainsKey([long]$len)) {
                                $dupeCandidates[[long]$len] = New-Object 'System.Collections.Generic.List[string]'
                            }
                            $dupeCandidates[[long]$len].Add($item.FullName)
                        }
                        if ($len -ge 100MB) {
                            $big.Add([pscustomobject]@{ Path = $item.FullName; Size = $len; Date = $item.LastWriteTime })
                        }
                    }
                    if ($enumerated % 500 -eq 0) {
                        $state.Folders = $order.Count
                        $state.Files = $nFiles + $cnt
                        $state.Bytes = $scanned + $sum
                        $state.CurrentPath = $path
                        $state.CurrentEntries = $enumerated
                        $state.Elapsed = $sw.Elapsed.TotalSeconds
                    }
                }
            } catch { $denied++ }
            $own[$path] = $sum; $total[$path] = $sum; $files[$path] = $cnt
            $children[$path] = $kids
            $nFiles += $cnt; $scanned += $sum
            $state.Folders = $order.Count
            $state.Files = $nFiles
            $state.Bytes = $scanned
            $state.CurrentPath = $path
            $state.CurrentEntries = $enumerated
            $state.Elapsed = $sw.Elapsed.TotalSeconds
            $state.Denied = $denied
            $state.HardLinksSkipped = $hardLinksSkipped
            if ($state.Cancel) { break }
        }
        for ($j = $order.Count - 1; $j -ge 1; $j--) {
            $p = $order[$j]; $par = $parentOf[$p]
            $total[$par] += $total[$p]
            $files[$par] += $files[$p]
        }
        $duplicates = New-Object System.Collections.Generic.List[object]
        if ($findDuplicates -and -not $state.Cancel) {
            $state.Status = 'Hashing'
            $state.HashProgress = 0
            $sha = [Security.Cryptography.SHA256]::Create()
            try {
                foreach ($entry in $dupeCandidates.GetEnumerator()) {
                    if ($state.Cancel) { break }
                    if ($entry.Value.Count -lt 2) { continue }
                    $byHash = New-Object 'System.Collections.Generic.Dictionary[string,System.Collections.Generic.List[string]]' ([StringComparer]::OrdinalIgnoreCase)
                    foreach ($filePath in $entry.Value) {
                        if ($state.Cancel) { break }
                        try {
                            $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
                            $stream = [IO.File]::Open($filePath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
                            try { $digest = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') } finally { $stream.Dispose() }
                            if (-not $byHash.ContainsKey($digest)) { $byHash[$digest] = New-Object System.Collections.Generic.List[string] }
                            $byHash[$digest].Add($filePath)
                        } catch { $denied++ }
                    }
                    foreach ($same in $byHash.GetEnumerator()) {
                        if ($same.Value.Count -gt 1) {
                            $duplicates.Add([pscustomobject]@{ Size = [long]$entry.Key; Hash = $same.Key; Paths = @($same.Value.ToArray()) })
                        }
                    }
                    $state.HashProgress++
                }
            } finally { $sha.Dispose() }
        }
        $sw.Stop()
        $state.Elapsed = $sw.Elapsed.TotalSeconds
        $state.Status = 'Complete'
        [pscustomobject]@{
            Root = $root; Own = $own; Total = $total; Files = $files
            ParentOf = $parentOf; Children = $children; Big = $big
            Duplicates = @($duplicates.ToArray()); DuplicatesScanned = [bool]($findDuplicates -and -not $state.Cancel)
            Current = $root; Scanned = $scanned; Partial = [bool]$state.Cancel
            FolderCount = $order.Count; FileCount = $nFiles
            Denied = $denied; HardLinksSkipped = $hardLinksSkipped; Elapsed = $sw.Elapsed.TotalSeconds
        }
    }
    catch {
        $state.Error = $_.Exception.ToString()
        $state.Status = 'Failed'
    }
}

$script:scanPowerShell = $null
$script:scanAsync = $null
$script:scanShared = $null
$script:scanRoot = $null
$script:scanTimer = New-Object System.Windows.Forms.Timer
$script:scanTimer.Interval = 200

function Complete-Scan {
    if (-not $script:scanPowerShell -or -not $script:scanAsync) { return }
    $script:scanTimer.Stop()
    $root = $script:scanRoot
    try {
        $output = @($script:scanPowerShell.EndInvoke($script:scanAsync))
        if ($script:scanShared.Error) { Write-AppLog ('Background scan failed: ' + $script:scanShared.Error); throw $script:scanShared.Error }
        if ($output.Count -eq 0) { throw 'Фоновое сканирование не вернуло результат.' }
        $result = $output[$output.Count - 1]
        $script:results[$root] = $result
        $msg = 'Готово за {0:N0} сек  ·  {1:N0} файлов в {2:N0} папках  ·  всего {3}' -f $result.Elapsed, $result.FileCount, $result.FolderCount, (Fmt $result.Scanned)
        if ($result.DuplicatesScanned) { $msg += '  ·  групп дубликатов: ' + $result.Duplicates.Count }
        if ($result.Partial) { $msg = 'Остановлено, результаты неполные  ·  ' + $msg }
        if ($result.HardLinksSkipped -gt 0) { $msg += "  ·  исключено повторных hard links: $($result.HardLinksSkipped)" }
        if ($result.Denied -gt 0) {
            $msg += "  ·  нет доступа к $($result.Denied) папкам"
            if (-not $script:isAdmin) { $msg += ' (чтобы видеть всё: шестерёнка → «Перезапустить от администратора»)' }
        }
        $lblStatus.Text = $msg
        Set-Busy $false
        Refresh-Sidebar
        Refresh-Main
    }
    catch {
        Set-Busy $false
        $lblStatus.Text = 'Не удалось завершить сканирование'
        Show-Error $_
    }
    finally {
        try { $script:scanPowerShell.Dispose() } catch {}
        $script:scanPowerShell = $null
        $script:scanAsync = $null
        $script:scanShared = $null
        $script:scanRoot = $null
    }
}

$script:scanTimer.add_Tick({
    if ($form.IsDisposed) {
        if ($script:scanShared) { $script:scanShared.Cancel = $true }
        $script:scanTimer.Stop()
        return
    }
    if ($script:scanAsync -and $script:scanAsync.IsCompleted) {
        Complete-Scan
        return
    }
    if ($script:scanShared) {
        $state = $script:scanShared
        $status = if ($state.Status -eq 'Hashing') { 'Сравнение SHA-256… обработано групп размеров: ' + $state.HashProgress } else { 'Папок: {0:N0}   ·   файлов: {1:N0}   ·   в текущей папке: {2:N0}   ·   {3:N0} сек' -f $state.Folders, $state.Files, $state.CurrentEntries, $state.Elapsed }
        Set-Empty $G.Search "Сканирую $script:scanRoot" $status $state.CurrentPath
    }
})

function Start-Scan([string]$root, [switch]$FindDuplicates) {
    if (-not $root -or -not (Test-Path -LiteralPath $root)) { return }
    if ($script:scanning) { return }
    $root = ([IO.DirectoryInfo]$root).FullName
    $script:scanning = $root
    $script:sel = $root
    $script:scanRoot = $root
    $script:cancel = $false
    $script:scanShared = [hashtable]::Synchronized(@{
        Cancel = $false; Status = 'Running'; Error = $null; HashProgress = 0
        Folders = 0; Files = 0L; Bytes = 0L; CurrentPath = $root
        CurrentEntries = 0L; Elapsed = 0.0; Denied = 0; HardLinksSkipped = 0L
    })
    Set-Busy $true
    $lb.Invalidate()
    foreach ($cx in @($lvFolders, $lvFiles, $tipsPanel, $treemapPanel, $duplicatesPanel)) { $cx.Visible = $false }
    $emPanel.Visible = $true
    $lblCrumb.Text = $root
    $lblCrumbSub.Text = 'идёт сканирование в фоновом режиме…'
    Set-Icon $icoUp ($false); Set-Icon $icoExplore ($false); Set-Icon $icoReport ($false)
    Set-Empty $G.Search "Сканирую $root" 'Подготовка фонового потока…' ''
    try {
        $script:scanPowerShell = [PowerShell]::Create()
        [void]$script:scanPowerShell.AddScript($script:scanWorker.ToString())
        [void]$script:scanPowerShell.AddArgument($root)
        [void]$script:scanPowerShell.AddArgument($script:scanShared)
        [void]$script:scanPowerShell.AddArgument([bool]$FindDuplicates)
        $script:scanAsync = $script:scanPowerShell.BeginInvoke()
        $script:scanTimer.Start()
    }
    catch {
        if ($script:scanPowerShell) { try { $script:scanPowerShell.Dispose() } catch {} }
        $script:scanPowerShell = $null
        $script:scanAsync = $null
        $script:scanShared = $null
        $script:scanRoot = $null
        Set-Busy $false
        throw
    }
}
# ---------------------------------------------------------------------
#  Основная область
# ---------------------------------------------------------------------
function Get-Current { if ($script:results.ContainsKey($script:sel)) { $script:results[$script:sel] } else { $null } }

function Show-Only($ctrl) {
    foreach ($cx in @($lvFolders, $lvFiles, $tipsPanel, $treemapPanel, $duplicatesPanel, $emPanel)) { $cx.Visible = ($cx -eq $ctrl) }
}

function Matches([string]$text) {
    $q = $txtSearch.Text.Trim()
    (-not $q) -or ($text.IndexOf($q, [StringComparison]::OrdinalIgnoreCase) -ge 0)
}

function Refresh-Main {
    Update-Rail
    if ($script:scanning) { return }
    Set-Icon $icoReport ([bool](Get-Current))

    $S = Get-Current
    $item = $lb.SelectedItem
    if (-not $S) {
        Show-Only $emPanel
        $lblCrumb.Text = if ($item) { $item.Title } else { 'Анализатор диска' }
        $lblCrumbSub.Text = if ($item) { $item.Sub } else { '' }
        Set-Icon $icoUp ($false); Set-Icon $icoExplore ([bool]$item)
        Set-Empty $G.Drive 'Ещё не просканировано' `
            'Двойной клик по диску слева или кнопка «Сканировать»  ·  F5' `
            'Программа только показывает, что занимает место — ничего не удаляет'
        return
    }

    switch ($script:view) {
        'folders' { Show-Folder $S.Current }
        'files'   { Fill-BigFiles $S }
        'tips'    { Fill-Tips $S }
        'treemap' { Show-Treemap $S }
        'duplicates' { Fill-Duplicates $S }
    }
}

function Paint-Treemap($gfx) {
    $gfx.Clear($C.Bg)
    $script:treemapHits = @()
    $S = Get-Current
    if (-not $S) { return }
    $path = $S.Current
    if (-not $S.Total.ContainsKey($path)) { $path = $S.Root }
    $items = New-Object System.Collections.Generic.List[object]
    foreach ($kid in $S.Children[$path]) {
        if ($S.Total.ContainsKey($kid) -and $S.Total[$kid] -gt 0) {
            $items.Add([pscustomobject]@{ Name = [IO.Path]::GetFileName($kid); Path = $kid; Size = [double]$S.Total[$kid] })
        }
    }
    if ($S.Own[$path] -gt 0) {
        $items.Add([pscustomobject]@{ Name = 'Файлы в этой папке'; Path = $null; Size = [double]$S.Own[$path] })
    }
    $items = @($items | Sort-Object Size -Descending | Select-Object -First 40)
    if (-not $items.Count) {
        DT $gfx 'В этой папке нет данных для карты' $F.Empty (Rect (Px 20) (Px 20) ($treemapPanel.ClientSize.Width - (Px 40)) (Px 40)) $C.Sub $TF_L
        return
    }
    $gap = Px 4
    $x = Px 8
    $y = Px 8
    $w = [Math]::Max(1, $treemapPanel.ClientSize.Width - (Px 16))
    $h = [Math]::Max(1, $treemapPanel.ClientSize.Height - (Px 16))
    $sum = [double](($items | Measure-Object Size -Sum).Sum)
    $palette = @($C.Accent, $C.Folder, $C.Green, $C.Orange, (Rgb 105 145 210), (Rgb 150 115 190), (Rgb 70 160 160), (Rgb 190 120 100))
    $remainingW = $w
    for ($i = 0; $i -lt $items.Count; $i++) {
        $it = $items[$i]
        $rw = if ($i -eq $items.Count - 1) { $remainingW } else { [Math]::Max((Px 34), [int][Math]::Floor($w * $it.Size / $sum)) }
        $rw = [Math]::Min($rw, $remainingW)
        if ($rw -lt 1) { continue }
        $r = Rect $x $y ([Math]::Max(1, $rw - $gap)) ($h - $gap)
        Fill-Round $gfx $palette[$i % $palette.Count] $r.X $r.Y $r.Width $r.Height (Px 7)
        if ($r.Width -gt (Px 80) -and $r.Height -gt (Px 42)) {
            DT $gfx $it.Name $F.UiBold (Rect ($r.X + (Px 8)) ($r.Y + (Px 7)) ($r.Width - (Px 16)) (Px 24)) ([System.Drawing.Color]::White) $TF_L
            DT $gfx (Fmt $it.Size) $F.Small (Rect ($r.X + (Px 8)) ($r.Y + (Px 31)) ($r.Width - (Px 16)) (Px 20)) ([System.Drawing.Color]::FromArgb(235,255,255,255)) $TF_L
        }
        $script:treemapHits += [pscustomobject]@{ Rect = $r; Path = $it.Path }
        $x += $rw
        $remainingW -= $rw
        if ($remainingW -le 0) { break }
    }
}

function Show-Treemap($S) {
    if (-not $S) { return }
    if (-not $S.Total.ContainsKey($S.Current)) { $S.Current = $S.Root }
    $lblCrumb.Text = 'Карта диска'
    $lblCrumbSub.Text = 'Нажми на прямоугольник папки, чтобы перейти внутрь  ·  ' + $S.Current
    Set-Icon $icoUp ($S.Current -ne $S.Root)
    Set-Icon $icoExplore $true
    Show-Only $treemapPanel
    $treemapPanel.Invalidate()
}

function Show-Folder([string]$path) {
    $S = Get-Current
    if (-not $S) { return }
    if (-not $S.Total.ContainsKey($path)) { $path = $S.Root }
    $S.Current = $path
    $parentTotal = [double]$S.Total[$path]

    $rows = New-Object System.Collections.Generic.List[object]
    foreach ($kid in $S.Children[$path]) {
        if (-not $S.Total.ContainsKey($kid)) { continue }
        $name = [IO.Path]::GetFileName($kid)
        if (-not (Matches $name)) { continue }
        $rows.Add([pscustomobject]@{ Name = $name; Size = $S.Total[$kid]; Files = ('{0:N0}' -f $S.Files[$kid]); Path = $kid; Kind = 'dir' })
    }

    # Файлы этой папки читаем с диска прямо сейчас, чтобы показать каждый
    $fileRows = New-Object System.Collections.Generic.List[object]
    try {
        foreach ($fi in ([IO.DirectoryInfo]$path).EnumerateFiles()) {
            if (([int]$fi.Attributes -band 0x00401000) -ne 0) { continue }   # не скачанные файлы OneDrive
            if (-not (Matches $fi.Name)) { continue }
            $fileRows.Add([pscustomobject]@{ Name = $fi.Name; Size = $fi.Length; Files = $fi.LastWriteTime.ToString('dd.MM.yyyy'); Path = $fi.FullName; Kind = 'file' })
        }
    } catch {}
    $fileRows = @($fileRows | Sort-Object Size -Descending)
    $limit = 1000
    if ($fileRows.Count -gt $limit) {
        $rest = $fileRows[$limit..($fileRows.Count - 1)]
        $restSize = ($rest | Measure-Object Size -Sum).Sum
        $rows.AddRange([object[]]$fileRows[0..($limit - 1)])
        $rows.Add([pscustomobject]@{ Name = ('…и ещё {0:N0} мелких файлов' -f $rest.Count); Size = $restSize; Files = ''; Path = $null; Kind = 'rest' })
    } elseif ($fileRows.Count) {
        $rows.AddRange([object[]]$fileRows)
    }

    $rows = @($rows | Sort-Object Size -Descending)
    $max = if ($rows.Count) { [double]$rows[0].Size } else { 0 }

    $lvFolders.BeginUpdate()
    $lvFolders.Items.Clear()
    foreach ($r in $rows) {
        $pct = if ($parentTotal -gt 0) { 100.0 * $r.Size / $parentTotal } else { 0 }
        $it = New-Object System.Windows.Forms.ListViewItem($r.Name)
        [void]$it.SubItems.Add((Fmt $r.Size))
        [void]$it.SubItems.Add('')
        [void]$it.SubItems.Add(('{0:N1}' -f $pct))
        [void]$it.SubItems.Add([string]$r.Files)
        $it.Tag = [pscustomobject]@{
            Path       = $r.Path
            File       = ($r.Kind -eq 'file')
            Glyph      = if ($r.Kind -eq 'dir') { $G.Folder } else { $G.File }
            GlyphColor = if ($r.Kind -eq 'dir') { $C.Folder } else { $C.Sub }
            NameColor  = if ($r.Kind -eq 'rest') { $C.Sub } else { $null }
            Frac       = if ($max -gt 0) { $r.Size / $max } else { 0 }
            BarColor   = if ($pct -ge 30) { $C.Red } elseif ($pct -ge 10) { $C.Orange } else { $C.Accent }
        }
        [void]$lvFolders.Items.Add($it)
    }
    $lvFolders.EndUpdate()
    Fit-LastColumn $lvFolders

    $lblCrumb.Text = $path
    $sub = '{0}  ·  {1:N0} файлов' -f (Fmt $parentTotal), $S.Files[$path]
    if ($S.Partial) { $sub += '  ·  результаты неполные' }
    $lblCrumbSub.Text = $sub
    Set-Icon $icoUp ($path -ne $S.Root)
    Set-Icon $icoExplore ($true)

    if ($rows.Count) { Show-Only $lvFolders }
    else {
        Show-Only $emPanel
        if ($txtSearch.Text.Trim()) { Set-Empty $G.Search 'Ничего не найдено' 'Попробуй изменить запрос в поиске' '' }
        else { Set-Empty $G.Folder 'Папка пуста' '' '' }
    }
}

function Fill-BigFiles($S) {
    $lvFiles.BeginUpdate()
    $lvFiles.Items.Clear()
    $n = 0
    foreach ($bf in ($S.Big | Sort-Object Size -Descending)) {
        $name = [IO.Path]::GetFileName($bf.Path)
        if (-not (Matches $bf.Path)) { continue }
        if ($n -ge 300) { break }
        $it = New-Object System.Windows.Forms.ListViewItem($name)
        [void]$it.SubItems.Add((Fmt $bf.Size))
        [void]$it.SubItems.Add($bf.Date.ToString('dd.MM.yyyy'))
        [void]$it.SubItems.Add([IO.Path]::GetDirectoryName($bf.Path))
        $it.Tag = [pscustomobject]@{ Path = $bf.Path; File = $true; Glyph = $G.File; GlyphColor = $C.Sub; NameColor = $null }
        [void]$lvFiles.Items.Add($it)
        $n++
    }
    $lvFiles.EndUpdate()
    Fit-LastColumn $lvFiles

    $lblCrumb.Text = 'Большие файлы'
    $lblCrumbSub.Text = 'от 100 МБ  ·  найдено {0}  ·  {1}' -f $S.Big.Count, $S.Root
    Set-Icon $icoUp ($false); Set-Icon $icoExplore ($false)
    if ($n) { Show-Only $lvFiles }
    else {
        Show-Only $emPanel
        if ($txtSearch.Text.Trim()) { Set-Empty $G.Search 'Ничего не найдено' 'Попробуй изменить запрос в поиске' '' }
        else { Set-Empty $G.Ok 'Больших файлов нет' 'Здесь нет ни одного файла больше 100 МБ' '' }
    }
}

$TipChecks = @(
    @('Файл гибернации (hiberfil.sys)',   'C:\hiberfil.sys', $true,  'ok',
      'Отключить: cmd от администратора → powercfg -h off. Пропадут гибернация и быстрый запуск.'),
    @('Файл подкачки (pagefile.sys)',     'C:\pagefile.sys', $true,  'info',
      'Можно уменьшить или перенести на другой диск: Свойства системы → Быстродействие → Виртуальная память.'),
    @('Старая Windows (Windows.old)',     'C:\Windows.old', $false, 'ok',
      'Очистка диска → «Очистить системные файлы» → «Предыдущие установки Windows».'),
    @('Файлы установщика ($WINDOWS.~BT)', 'C:\$WINDOWS.~BT', $false, 'ok',
      'Очистка диска → «Очистить системные файлы» → «Временные файлы установки Windows».'),
    @('Скачанные обновления Windows',     'C:\Windows\SoftwareDistribution\Download', $false, 'ok',
      'Очистка диска → «Очистить системные файлы» → «Очистка обновлений Windows».'),
    @('Хранилище компонентов (WinSxS)',   'C:\Windows\WinSxS', $false, 'warn',
      'Вручную не трогать! Сжать: Dism /Online /Cleanup-Image /StartComponentCleanup. Реальный размер меньше.'),
    @('Установщики программ (Installer)', 'C:\Windows\Installer', $false, 'warn',
      'Вручную не трогать: сломается удаление и обновление программ.'),
    @('Временные файлы Windows',          'C:\Windows\Temp', $false, 'ok', 'Можно чистить.'),
    @('Твои временные файлы',             "$userDir\AppData\Local\Temp", $false, 'ok', 'Можно чистить.'),
    @('Корзина',                          'C:\$Recycle.Bin', $false, 'ok', 'Очистить корзину.'),
    @('Папка «Загрузки»',                 "$userDir\Downloads", $false, 'info',
      'Проверь вручную: там часто лежат старые установщики и архивы.')
)

# Размер системного файла (hiberfil.sys, pagefile.sys). Без прав администратора Windows
# не даёт открыть их напрямую, поэтому сначала берём размер из результатов сканирования.
function Get-FileSize($S, [string]$path) {
    foreach ($bf in $S.Big) { if ($bf.Path -eq $path) { return $bf.Size } }
    try {
        $dir = [IO.Path]::GetDirectoryName($path); $name = [IO.Path]::GetFileName($path)
        foreach ($fi in ([IO.DirectoryInfo]$dir).EnumerateFiles($name)) { return $fi.Length }
    } catch {}
    $null
}

function Fill-Duplicates($S) {
    if (-not $S) { return }
    $lvDuplicates.BeginUpdate()
    $lvDuplicates.Items.Clear()
    $groups = @($S.Duplicates)
    foreach ($group in $groups) {
        $paths = @($group.Paths)
        if (-not $paths.Count -or -not (Matches $paths[0])) { continue }
        $it = New-Object System.Windows.Forms.ListViewItem($paths[0])
        [void]$it.SubItems.Add((Fmt $group.Size))
        [void]$it.SubItems.Add([string]$paths.Count)
        [void]$it.SubItems.Add((Fmt ($group.Size * ($paths.Count - 1))))
        $it.Tag = [pscustomobject]@{ Path = $paths[0]; File = $true; Glyph = $G.File; GlyphColor = $C.Sub; NameColor = $null; Paths = $paths }
        [void]$lvDuplicates.Items.Add($it)
    }
    $lvDuplicates.EndUpdate()
    Fit-LastColumn $lvDuplicates
    $lblCrumb.Text = 'Поиск дубликатов'
    $lblCrumbSub.Text = $S.Root
    Set-Icon $icoUp $false
    Set-Icon $icoExplore $false
    if (-not $S.DuplicatesScanned) {
        $lblDuplicatesStatus.Text = 'Файлы от 1 МБ сравниваются по SHA-256. Ничего не удаляется.'
        $btnFindDuplicates.Text = 'Найти дубликаты'
    } else {
        $freed = [double](($groups | ForEach-Object { $_.Size * ($_.Paths.Count - 1) } | Measure-Object -Sum).Sum)
        $lblDuplicatesStatus.Text = 'Групп: {0}  ·  Потенциально освобождается: {1}' -f $groups.Count, (Fmt $freed)
        $btnFindDuplicates.Text = 'Пересканировать'
    }
    Show-Only $duplicatesPanel
}

function Fill-Tips($S) {

    $lvTips.BeginUpdate()
    $lvTips.Items.Clear()
    $onC = $S.Root.StartsWith('C:\', [StringComparison]::OrdinalIgnoreCase)
    if ($onC) {
        foreach ($cx in $TipChecks) {
            if ($cx[2]) { $sv = Get-FileSize $S $cx[1] }
            elseif ($S.Total.ContainsKey($cx[1])) { $sv = $S.Total[$cx[1]] }
            else { $sv = 0 }
            if (-not $sv -or $sv -lt 50MB) { continue }
            if (-not (Matches ($cx[0] + ' ' + $cx[4]))) { continue }
            $it = New-Object System.Windows.Forms.ListViewItem($cx[0])
            [void]$it.SubItems.Add((Fmt $sv))
            [void]$it.SubItems.Add($cx[4])
            $glyph = switch ($cx[3]) { 'warn' { $G.Warn } 'ok' { $G.Ok } default { $G.Info } }
            $gcol  = switch ($cx[3]) { 'warn' { $C.Red } 'ok' { $C.Green } default { $C.Sub } }
            $it.Tag = [pscustomobject]@{ Path = $null; Glyph = $glyph; GlyphColor = $gcol; NameColor = $null }
            [void]$lvTips.Items.Add($it)
        }
        if ($S.Root -eq 'C:\' -and -not $S.Partial) {
            $d = New-Object IO.DriveInfo 'C'
            $hidden = ($d.TotalSize - $d.TotalFreeSpace) - $S.Scanned
            if ($hidden -gt 2GB) {
                $it = New-Object System.Windows.Forms.ListViewItem('Скрытые системные данные')
                [void]$it.SubItems.Add((Fmt $hidden))
                [void]$it.SubItems.Add('Обычно это точки восстановления. Очистка диска → «Очистить системные файлы» → «Дополнительно».')
                $it.Tag = [pscustomobject]@{ Path = $null; Glyph = $G.Info; GlyphColor = $C.Orange; NameColor = $null }
                [void]$lvTips.Items.Add($it)
            }
        }
    }
    $lvTips.EndUpdate()
    Fit-LastColumn $lvTips

    $lblCrumb.Text = 'Советы по очистке'
    $lblCrumbSub.Text = 'что занимает место на C: и можно ли это безопасно освободить'
    Set-Icon $icoUp ($false); Set-Icon $icoExplore ($false)
    if ($lvTips.Items.Count) { Show-Only $tipsPanel }
    else {
        Show-Only $emPanel
        if (-not $onC) { Set-Empty $G.Bulb 'Советы есть только для диска C:' 'Выбери слева диск C: и просканируй его' '' }
        else { Set-Empty $G.Ok 'Ничего крупного не найдено' 'Известные «пожиратели места» занимают меньше 50 МБ' '' }
    }
}

function Go-Up {
    $S = Get-Current
    if ($script:scanning -or -not $S -or $script:view -notin @('folders','treemap') -or $S.Current -eq $S.Root) { return }
    $from = $S.Current
    if ($script:view -eq 'treemap') {
        $S.Current = $S.ParentOf[$from]
        Show-Treemap $S
        return
    }
    Show-Folder $S.ParentOf[$from]
    foreach ($it in $lvFolders.Items) {
        if ($it.Tag.Path -eq $from) { $it.Selected = $true; $it.Focused = $true; $it.EnsureVisible(); break }
    }
}

function Open-Selected {
    if ($lvFolders.SelectedItems.Count -eq 0) { return }
    $t = $lvFolders.SelectedItems[0].Tag
    if (-not $t.Path) { return }
    if ($t.File) { Open-InExplorer $t.Path -Select }
    else { $txtSearch.Text = ''; Show-Folder $t.Path }
}

# ---------------------------------------------------------------------
#  Отчёт в текстовый файл (чтобы отправить на разбор)
# ---------------------------------------------------------------------
function Add-Tree($rep, $S, [string]$path, [int]$depth, [double]$min) {
    if ($depth -ge 7 -or $rep.Count -gt 700) { return }
    $kids = @($S.Children[$path] | Where-Object { $S.Total.ContainsKey($_) -and $S.Total[$_] -ge $min } |
              Sort-Object { $S.Total[$_] } -Descending)
    $ownShown = $false
    foreach ($kid in $kids) {
        if (-not $ownShown -and $S.Own[$path] -ge $min -and $S.Own[$path] -ge $S.Total[$kid]) {
            $rep.Add(('{0,10}  {1}[файлы прямо в этой папке]' -f (Fmt $S.Own[$path]), ('    ' * $depth)))
            $ownShown = $true
        }
        $rep.Add(('{0,10}  {1}{2}' -f (Fmt $S.Total[$kid]), ('    ' * $depth), [IO.Path]::GetFileName($kid)))
        Add-Tree $rep $S $kid ($depth + 1) $min
    }
    if (-not $ownShown -and $S.Own[$path] -ge $min) {
        $rep.Add(('{0,10}  {1}[файлы прямо в этой папке]' -f (Fmt $S.Own[$path]), ('    ' * $depth)))
    }
}

function Export-Report {
    $S = Get-Current
    if (-not $S -or $script:scanning) { return }
    $root = $S.Root
    $rootTotal = [double]$S.Total[$root]
    $rep = New-Object System.Collections.Generic.List[string]
    $line = '=' * 90

    $rep.Add($line)
    $rep.Add('  ОТЧЁТ АНАЛИЗАТОРА ДИСКА')
    $rep.Add($line)
    $rep.Add(('Дата:               {0:dd.MM.yyyy HH:mm}' -f (Get-Date)))
    try {
        $os = Get-CimInstance Win32_OperatingSystem
        $rep.Add(('Система:            {0} ({1}), ОЗУ {2}' -f $os.Caption, $os.Version, (Fmt ($os.TotalVisibleMemorySize * 1KB))))
    } catch {}
    $rep.Add("Сканировалось:      $root")
    $drv = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($root))
    if ($drv.IsReady) {
        $rep.Add(('Диск {0}             всего {1}, занято {2}, свободно {3}' -f $drv.Name.TrimEnd('\'),
            (Fmt $drv.TotalSize), (Fmt ($drv.TotalSize - $drv.TotalFreeSpace)), (Fmt $drv.TotalFreeSpace)))
    }
    $rep.Add(('Найдено файлов:     {0:N0} общим объёмом {1}' -f $S.Files[$root], (Fmt $rootTotal)))
    if ($S.Partial) { $rep.Add('ВНИМАНИЕ:           сканирование было остановлено, данные неполные') }

    $min = [Math]::Max([double]200MB, $rootTotal * 0.005)
    $rep.Add('')
    $rep.Add($line)
    $rep.Add(('  ДЕРЕВО КРУПНЫХ ПАПОК  (от {0}, вложенные папки сдвинуты вправо)' -f (Fmt $min)))
    $rep.Add($line)
    $rep.Add(('{0,10}  {1}' -f (Fmt $rootTotal), $root))
    Add-Tree $rep $S $root 1 $min

    $rep.Add('')
    $rep.Add($line)
    $rep.Add('  САМЫЕ БОЛЬШИЕ ФАЙЛЫ  (от 100 МБ, первые 50)')
    $rep.Add($line)
    $bigs = @($S.Big | Sort-Object Size -Descending | Select-Object -First 50)
    if (-not $bigs.Count) { $rep.Add('  нет') }
    foreach ($bf in $bigs) { $rep.Add(('{0,10}  {1:dd.MM.yyyy}  {2}' -f (Fmt $bf.Size), $bf.Date, $bf.Path)) }

    if ($root.StartsWith('C:\', [StringComparison]::OrdinalIgnoreCase)) {
        $rep.Add('')
        $rep.Add($line)
        $rep.Add('  ИЗВЕСТНЫЕ МЕСТА')
        $rep.Add($line)
        foreach ($cx in $TipChecks) {
            if ($cx[2]) { $sv = Get-FileSize $S $cx[1] }
            elseif ($S.Total.ContainsKey($cx[1])) { $sv = $S.Total[$cx[1]] }
            else { $sv = $null }
            $size = if ($sv) { Fmt $sv } else { 'нет' }
            $rep.Add(('{0,10}  {1}  [{2}]' -f $size, $cx[0], $cx[1]))
        }
        if ($root -eq 'C:\' -and -not $S.Partial -and $drv.IsReady) {
            $hidden = [double]($drv.TotalSize - $drv.TotalFreeSpace) - $rootTotal
            if ($hidden -ge 0) {
                $rep.Add(('{0,10}  Не удалось посчитать (точки восстановления, системные файлы без доступа)' -f (Fmt $hidden)))
            } else {
                $rep.Add(('{0,10}  Найдено БОЛЬШЕ, чем занято на диске: системные файлы с жёсткими ссылками (WinSxS) посчитаны дважды' -f (Fmt (-$hidden))))
            }
        }
    }

    $rep.Add('')
    $rep.Add('Отправь этот файл в чат — по нему можно разобрать, что безопасно удалить.')

    $tag = if ($root.Length -le 3) { $root.Substring(0, 1) } else { [IO.Path]::GetFileName($root.TrimEnd('\')) }
    foreach ($ch in [IO.Path]::GetInvalidFileNameChars()) { $tag = $tag.Replace([string]$ch, '_') }
    $name = 'Отчёт_диска_{0}_{1:yyyy-MM-dd_HH-mm}.txt' -f $tag, (Get-Date)
    $out = Join-Path ([Environment]::GetFolderPath('Desktop')) $name
    $rep | Set-Content -LiteralPath $out -Encoding UTF8
    $lblStatus.Text = "Отчёт сохранён на рабочий стол: $name"
    Open-InExplorer $out -Select
}

# ---------------------------------------------------------------------
#  Настройки и обновление с GitHub
# ---------------------------------------------------------------------
$SettingsFile = Join-Path $env:APPDATA 'AnalizatorDisc\settings.json'

function Load-Settings {
    $st = @{ AutoUpdate = $true; ShortcutsDone = $false }
    try {
        if (Test-Path -LiteralPath $SettingsFile) {
            $j = Get-Content -LiteralPath $SettingsFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $j.AutoUpdate)    { $st.AutoUpdate    = [bool]$j.AutoUpdate }
            if ($null -ne $j.ShortcutsDone) { $st.ShortcutsDone = [bool]$j.ShortcutsDone }
        }
    } catch {}
    $st
}

function Save-Settings {
    try {
        New-Item -ItemType Directory -Force -Path (Split-Path $SettingsFile) | Out-Null
        [pscustomobject]$script:settings | ConvertTo-Json | Set-Content -LiteralPath $SettingsFile -Encoding UTF8
    } catch {}
}

$script:settings  = Load-Settings
$script:update    = $null     # найденное обновление: Version, Bytes
$script:updTask   = $null
$script:updMsg    = ''
$script:updSilent = $true
$script:setUi     = $null     # элементы открытого окна настроек

$updTimer = New-Object System.Windows.Forms.Timer
$updTimer.Interval = 300

function Start-UpdateCheck([bool]$silent) {
    if ($script:updTask) { return }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {}
    $wc = New-Object System.Net.WebClient
    $wc.Headers['User-Agent'] = 'AnalizatorDisc'
    $script:updSilent = $silent
    $script:updTask = $wc.DownloadDataTaskAsync($RawUrl + '?nocache=' + [DateTime]::UtcNow.Ticks)
    $updTimer.Start()
}

function Read-RemoteVersion([byte[]]$bytes) {
    $text = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF)
    if (-not $text.StartsWith('<# : batch part')) { return $null }
    $m = [regex]::Match($text, "\`$AppVersion\s*=\s*'([\d.]+)'")
    if (-not $m.Success) { return $null }
    [version]$m.Groups[1].Value
}

function Set-UpdateResult([string]$msg) {
    $script:updMsg = $msg
    if ($script:update) {
        $icoSettings.ForeColor = $C.Accent
        $lblStatus.ForeColor = $C.Accent
        $lblStatus.Text = 'Доступна новая версия {0}. Открой настройки (шестерёнка слева внизу), чтобы обновиться.' -f $script:update.Version
    } elseif (-not $script:updSilent) {
        $lblStatus.ForeColor = $C.Dim
        $lblStatus.Text = $msg
    }
    if ($script:setUi) { Update-SettingsUi }
}

$updTimer.add_Tick({
    $task = $script:updTask
    if (-not $task -or -not $task.IsCompleted) { return }
    $updTimer.Stop()
    $script:updTask = $null
    if ($task.IsFaulted -or $task.IsCanceled) {
        Set-UpdateResult 'Не удалось проверить обновления: нет связи с GitHub.'
        return
    }
    $bytes  = $task.Result
    $remote = Read-RemoteVersion $bytes
    if (-not $remote) {
        Set-UpdateResult 'Файл на GitHub не похож на программу — обновление пропущено.'
        return
    }
    if ($remote -gt [version]$AppVersion) {
        $script:update = [pscustomobject]@{ Version = $remote; Bytes = $bytes }
        Set-UpdateResult ('Доступна версия {0} (у тебя {1}).' -f $remote, $AppVersion)
    } else {
        Set-UpdateResult ('У тебя последняя версия ({0}).' -f $AppVersion)
    }
})

function Apply-Update {
    $u = $script:update
    if (-not $u) { return }
    if ($script:scanning) {
        Show-Message 'Дождись окончания сканирования или останови его.' 'Обновление' 'info' | Out-Null
        return
    }
    $path = $env:APP_PATH
    if (-not $path -or -not (Test-Path -LiteralPath $path)) {
        Show-Message "Не удалось найти файл программы. Скачай новую версию вручную со страницы:`n$RepoUrl" 'Обновление' 'warn' | Out-Null
        Start-Process $RepoUrl
        return
    }
    $tempPath = Join-Path ([IO.Path]::GetDirectoryName($path)) ('.DiskAnalyzer.update.{0}.tmp' -f [Guid]::NewGuid().ToString('N'))
    $backupPath = Join-Path $env:TEMP ('DiskAnalyzer.backup.{0:yyyyMMdd-HHmmss}.bat' -f (Get-Date))
    try {
        # Сначала проверяем временный файл, не затрагивая рабочую копию.
        [IO.File]::WriteAllBytes($tempPath, $u.Bytes)
        $verifiedVersion = Read-RemoteVersion ([IO.File]::ReadAllBytes($tempPath))
        if (-not $verifiedVersion -or $verifiedVersion -ne $u.Version) {
            throw 'Проверка скачанного файла не пройдена: версия или заголовок не совпадают.'
        }
        Copy-Item -LiteralPath $path -Destination $backupPath -Force
        # File.Replace выполняет замену в пределах одного тома и оставляет резервную копию.
        [IO.File]::Replace($tempPath, $path, $null, $true)
    } catch {
        if (Test-Path -LiteralPath $tempPath) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }
        Write-AppLog ('Update failed: ' + $_.Exception.ToString())
        Show-Message "Не получилось безопасно установить обновление:`n$($_.Exception.Message)`n`nИсходный файл сохранён." 'Обновление' 'error' | Out-Null
        return
    }
    Start-App $false
    $form.Close()
}

function Update-SettingsUi {
    $ui = $script:setUi
    if (-not $ui) { return }
    $busy = [bool]$script:updTask
    if ($script:update) {
        $ui.Status.Text = 'Доступна версия {0}. Программа скачает её с GitHub, заменит свой файл и перезапустится.' -f $script:update.Version
        $ui.Status.ForeColor = $C.Accent
        $ui.Button.Text = 'Обновить до {0}' -f $script:update.Version
    } else {
        $ui.Status.Text = if ($busy) { 'Проверяю обновления…' } elseif ($script:updMsg) { $script:updMsg } else { 'Обновления ещё не проверялись.' }
        $ui.Status.ForeColor = $C.Sub
        $ui.Button.Text = 'Проверить обновления'
    }
    $ui.Button.Enabled = -not $busy
}

function New-FlatButton([string]$text, $back, $hover, $fore) {
    $btn = New-Object System.Windows.Forms.Button
    Set-RoundStyle $btn $back $hover
    $btn.ForeColor = $fore
    $btn.Font = $F.UiBold
    $btn.Text = $text
    $btn
}

# Тёмное окно-диалог в стиле приложения
function New-DarkDialog([string]$title, [int]$w, [int]$h) {
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = $title
    $dlg.FormBorderStyle = 'FixedDialog'
    $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false
    $dlg.ShowInTaskbar = $false
    $dlg.StartPosition = if ($form -and $form.Visible) { 'CenterParent' } else { 'CenterScreen' }
    $dlg.BackColor = $C.Bg; $dlg.ForeColor = $C.Text; $dlg.Font = $F.Ui
    $dlg.ClientSize = Sz (Px $w) (Px $h)
    $dlg.KeyPreview = $true
    if ($AppIcon) { $dlg.Icon = $AppIcon }
    $dlg.add_HandleCreated({ Dark-Title $this.Handle })
    $dlg
}

function Show-DarkDialog($dlg) {
    if ($form -and $form.Visible) { [void]$dlg.ShowDialog($form) } else { [void]$dlg.ShowDialog() }
    $res = $dlg.DialogResult
    $dlg.Dispose()
    $res
}

function New-DlgLabel($parent, [string]$text, $font, $color, [int]$x, [int]$y) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text; $l.Font = $font; $l.ForeColor = $color; $l.BackColor = $parent.BackColor
    $l.AutoSize = $true; $l.Location = Pt (Px $x) (Px $y)
    $parent.Controls.Add($l)
    $l
}

# Сообщение: kind = info | warn | error | ok; buttons = 'OK' или 'YesNo'
function Show-Message([string]$text, [string]$title = 'Анализатор диска', [string]$kind = 'info', [string]$buttons = 'OK', [string]$yesText = 'Да') {
    $w = 440
    $dlg = New-DarkDialog $title $w 200
    $glyph = switch ($kind) { 'warn' { $G.Warn } 'error' { $G.Warn } 'ok' { $G.Ok } default { $G.Info } }
    $gcol  = switch ($kind) { 'warn' { $C.Orange } 'error' { $C.Red } 'ok' { $C.Green } default { $C.Accent } }

    $ico = New-Object System.Windows.Forms.Label
    $ico.Text = $glyph; $ico.Font = New-Object System.Drawing.Font('Segoe MDL2 Assets', 22)
    $ico.ForeColor = $gcol; $ico.AutoSize = $true; $ico.Location = Pt (Px 22) (Px 22)
    $dlg.Controls.Add($ico)

    $head = New-DlgLabel $dlg $title $F.Title $C.Text 66 20
    $body = New-DlgLabel $dlg $text $F.Ui $C.Sub 68 52
    $body.MaximumSize = Sz (Px ($w - 92)) 0

    $btnY = [Math]::Max((Px 100), $body.Bottom + (Px 22))
    $dlg.ClientSize = Sz (Px $w) ($btnY + (Px 58))

    $ok = New-FlatButton $(if ($buttons -eq 'YesNo') { $yesText } else { 'OK' }) $C.Accent $C.AccentHover ([System.Drawing.Color]::White)
    $ok.Size = Sz (Px 120) (Px 36)
    $ok.DialogResult = if ($buttons -eq 'YesNo') { 'Yes' } else { 'OK' }
    $ok.Location = Pt ($dlg.ClientSize.Width - $ok.Width - (Px 22)) $btnY
    $dlg.Controls.Add($ok)
    $dlg.AcceptButton = $ok
    if ($buttons -eq 'YesNo') {
        $no = New-FlatButton 'Отмена' $C.Field $C.Hover $C.Text
        $no.Size = Sz (Px 110) (Px 36); $no.DialogResult = 'No'
        $no.Location = Pt ($ok.Left - $no.Width - (Px 10)) $btnY
        $dlg.Controls.Add($no)
        $dlg.CancelButton = $no
    } else {
        $dlg.CancelButton = $ok
    }
    Show-DarkDialog $dlg
}

function Show-About {
    $dlg = New-DarkDialog 'О программе' 480 520

    $logo = New-Object System.Windows.Forms.PictureBox
    $logo.Size = Sz (Px 64) (Px 64); $logo.Location = Pt (Px 26) (Px 26)
    $logo.SizeMode = 'Zoom'
    $logo.Image = New-AppBitmap (Px 64)
    $dlg.Controls.Add($logo)

    New-DlgLabel $dlg 'Анализатор диска' (New-Object System.Drawing.Font('Segoe UI Semibold', 15)) $C.Text 104 28 | Out-Null
    New-DlgLabel $dlg "Версия $AppVersion" $F.Ui $C.Sub 106 62 | Out-Null

    $desc = New-DlgLabel $dlg 'Показывает, какие папки и файлы занимают место на диске. Сама программа ничего не удаляет и не меняет — только смотрит.' $F.Ui $C.Sub 26 110
    $desc.MaximumSize = Sz (Px 428) 0

    $sep = New-Object System.Windows.Forms.Panel
    $sep.BackColor = $C.Line; $sep.Location = Pt (Px 26) (Px 166); $sep.Size = Sz (Px 428) 1
    $dlg.Controls.Add($sep)

    New-DlgLabel $dlg 'Горячие клавиши' $F.UiBold $C.Text 26 182 | Out-Null
    $keys = @(
        @('Двойной клик по диску', 'сканировать'),
        @('Двойной клик / Enter',  'открыть папку'),
        @('Backspace',             'на уровень вверх'),
        @('F5',                    'сканировать заново'),
        @('Ctrl+S',                'сохранить отчёт'),
        @('Ctrl+F',                'поиск'),
        @('Ctrl+B',                'скрыть панель дисков')
    )
    $y = 214
    foreach ($kv in $keys) {
        $chip = New-Object System.Windows.Forms.Label
        $chip.Text = $kv[0]; $chip.Font = $F.Small; $chip.ForeColor = $C.Text; $chip.BackColor = $C.Field
        $chip.AutoSize = $true; $chip.Padding = New-Object System.Windows.Forms.Padding((Px 6), (Px 2), (Px 6), (Px 3))
        $chip.Location = Pt (Px 26) (Px $y)
        $dlg.Controls.Add($chip)
        New-DlgLabel $dlg $kv[1] $F.Ui $C.Sub 220 ($y + 1) | Out-Null
        $y += 30
    }

    $sep2 = New-Object System.Windows.Forms.Panel
    $sep2.BackColor = $C.Line; $sep2.Location = Pt (Px 26) (Px ($y + 8)); $sep2.Size = Sz (Px 428) 1
    $dlg.Controls.Add($sep2)

    $link = New-Object System.Windows.Forms.LinkLabel
    $link.Text = 'github.com/zena-grai/AnalizatorDisc'
    $link.LinkColor = $C.Accent; $link.ActiveLinkColor = $C.AccentHover; $link.VisitedLinkColor = $C.Accent
    $link.LinkBehavior = 'HoverUnderline'; $link.BackColor = $C.Bg
    $link.AutoSize = $true; $link.Location = Pt (Px 26) (Px ($y + 30))
    $link.add_LinkClicked({ Start-Process $RepoUrl })
    $dlg.Controls.Add($link)

    $mode = if ($script:isAdmin) { 'Запущено с правами администратора' } else { 'Запущено без прав администратора' }
    New-DlgLabel $dlg $mode $F.Small $C.Dim 26 ($y + 54) | Out-Null

    $ok = New-FlatButton 'Закрыть' $C.Accent $C.AccentHover ([System.Drawing.Color]::White)
    $ok.Size = Sz (Px 120) (Px 36); $ok.DialogResult = 'OK'
    $ok.Location = Pt ($dlg.ClientSize.Width - $ok.Width - (Px 26)) (Px ($y + 36))
    $dlg.Controls.Add($ok)
    $dlg.AcceptButton = $ok; $dlg.CancelButton = $ok
    $dlg.ClientSize = Sz (Px 480) (Px ($y + 96))
    Show-DarkDialog $dlg | Out-Null
}

function Show-Settings {
    $dlg = New-DarkDialog 'Настройки' 460 470

    $logo = New-Object System.Windows.Forms.PictureBox
    $logo.Size = Sz (Px 44) (Px 44); $logo.Location = Pt (Px 24) (Px 22)
    $logo.SizeMode = 'Zoom'
    $logo.Image = New-AppBitmap (Px 44)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = 'Анализатор диска'; $title.Font = $F.Title; $title.AutoSize = $true
    $title.Location = Pt (Px 80) (Px 20)

    $ver = New-Object System.Windows.Forms.Label
    $ver.Text = "Версия $AppVersion  ·  только просмотр, ничего не удаляет"
    $ver.Font = $F.Small; $ver.ForeColor = $C.Sub; $ver.AutoSize = $true
    $ver.Location = Pt (Px 82) (Px 48)

    $link = New-Object System.Windows.Forms.LinkLabel
    $link.Text = 'github.com/zena-grai/AnalizatorDisc'
    $link.LinkColor = $C.Accent; $link.ActiveLinkColor = $C.AccentHover; $link.VisitedLinkColor = $C.Accent
    $link.LinkBehavior = 'HoverUnderline'
    $link.AutoSize = $true; $link.Location = Pt (Px 24) (Px 84)
    $link.add_LinkClicked({ Start-Process $RepoUrl })

    $sep = New-Object System.Windows.Forms.Panel
    $sep.BackColor = $C.Line; $sep.Location = Pt (Px 24) (Px 116); $sep.Size = Sz (Px 412) 1

    $sect = New-Object System.Windows.Forms.Label
    $sect.Text = 'Обновления'; $sect.Font = $F.UiBold; $sect.AutoSize = $true
    $sect.Location = Pt (Px 24) (Px 130)

    $chk = New-Object System.Windows.Forms.CheckBox
    $chk.Text = 'Проверять обновления при запуске'
    $chk.AutoSize = $true; $chk.ForeColor = $C.Text
    $chk.FlatStyle = 'Flat'
    $chk.FlatAppearance.BorderColor = $C.Sub
    $chk.FlatAppearance.CheckedBackColor = $C.Accent
    $chk.Location = Pt (Px 24) (Px 158)
    $chk.Checked = [bool]$script:settings.AutoUpdate
    $chk.add_CheckedChanged({ $script:settings.AutoUpdate = $this.Checked; Save-Settings })

    $status = New-Object System.Windows.Forms.Label
    $status.AutoSize = $false; $status.Size = Sz (Px 412) (Px 44)
    $status.Location = Pt (Px 24) (Px 192); $status.ForeColor = $C.Sub

    $btnUpd = New-FlatButton 'Проверить обновления' $C.Accent $C.AccentHover ([System.Drawing.Color]::White)
    $btnUpd.Size = Sz (Px 210) (Px 36); $btnUpd.Location = Pt (Px 24) (Px 240)
    $btnUpd.add_Click({
        # главное окно закрываем только после того, как закроется это окно
        if ($script:update) { $script:pending = 'update'; $this.FindForm().Close(); return }
        Start-UpdateCheck $false
        Update-SettingsUi
    })

    $sep2 = New-Object System.Windows.Forms.Panel
    $sep2.BackColor = $C.Line; $sep2.Location = Pt (Px 24) (Px 296); $sep2.Size = Sz (Px 412) 1

    $sectAdm = New-Object System.Windows.Forms.Label
    $sectAdm.Text = 'Права администратора'; $sectAdm.Font = $F.UiBold; $sectAdm.AutoSize = $true
    $sectAdm.Location = Pt (Px 24) (Px 310)

    $admInfo = New-Object System.Windows.Forms.Label
    $admInfo.AutoSize = $false; $admInfo.Size = Sz (Px 412) (Px 40)
    $admInfo.Location = Pt (Px 24) (Px 336); $admInfo.ForeColor = $C.Sub
    $admInfo.Text = if ($script:isAdmin) {
        'Сейчас программа запущена от администратора и видит все системные папки.'
    } else {
        'Без прав не видно несколько закрытых системных папок. Твои файлы, игры и программы видно и так.'
    }

    $btnAdmin = New-FlatButton 'Перезапустить от администратора' $C.Field $C.Hover $C.Text
    $btnAdmin.Size = Sz (Px 270) (Px 36); $btnAdmin.Location = Pt (Px 24) (Px 382)
    $btnAdmin.Visible = -not $script:isAdmin
    $btnAdmin.add_Click({ $script:pending = 'admin'; $this.FindForm().Close() })

    $btnClose = New-FlatButton 'Закрыть' $C.Accent $C.AccentHover ([System.Drawing.Color]::White)
    $btnClose.Size = Sz (Px 110) (Px 36)
    $btnClose.Location = Pt (Px 326) (Px $(if ($script:isAdmin) { 382 } else { 430 }))
    $btnClose.DialogResult = 'Cancel'
    $dlg.CancelButton = $btnClose
    $dlg.ClientSize = Sz (Px 460) (Px $(if ($script:isAdmin) { 438 } else { 486 }))

    $dlg.Controls.AddRange(@($logo, $title, $ver, $link, $sep, $sect, $chk, $status, $btnUpd, $sep2, $sectAdm, $admInfo, $btnAdmin, $btnClose))
    $script:setUi = @{ Status = $status; Button = $btnUpd }
    Update-SettingsUi
    $script:pending = $null
    Show-DarkDialog $dlg | Out-Null
    $script:setUi = $null
    switch ($script:pending) {
        'update' { Apply-Update }
        'admin'  { Restart-AsAdmin }
    }
    $script:pending = $null
}

# ---------------------------------------------------------------------
#  Запуск без консоли: маленький .exe-запускатор и ярлыки
# ---------------------------------------------------------------------
$script:isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

$AppDir      = Join-Path $env:LOCALAPPDATA 'AnalizatorDisc'
$LauncherExe = Join-Path $AppDir 'AnalizatorDisc.exe'
$LauncherCfg = Join-Path $AppDir 'launcher.txt'
$LauncherVer = '1'

# Исходник запускатора: читает путь к .bat из launcher.txt и запускает PowerShell без окна
$LauncherSource = @'
using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

static class Launcher {
    [STAThread]
    static void Main(string[] args) {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string cfg = Path.Combine(dir, "launcher.txt");
        string bat = File.Exists(cfg) ? File.ReadAllText(cfg).Trim() : "";
        if (bat.Length == 0 || !File.Exists(bat)) {
            MessageBox.Show("Не найден файл программы DiskAnalyzer.bat:\n" + bat +
                "\n\nСкачай его со страницы github.com/zena-grai/AnalizatorDisc и запусти один раз.",
                "Анализатор диска", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }
        ProcessStartInfo psi = new ProcessStartInfo("powershell.exe",
            "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command \"iex ([IO.File]::ReadAllText($env:APP_PATH))\"");
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.EnvironmentVariables["APP_PATH"] = bat;
        Process.Start(psi);
    }
}
'@

function Install-Launcher {
    if (-not $env:APP_PATH -or -not (Test-Path -LiteralPath $env:APP_PATH)) { return }
    New-Item -ItemType Directory -Force -Path $AppDir | Out-Null

    # путь к .bat обновляем каждый раз: файл могли перенести
    [IO.File]::WriteAllText($LauncherCfg, $env:APP_PATH, (New-Object Text.UTF8Encoding($false)))

    $ico = Join-Path $AppDir 'app.ico'
    $stamp = Join-Path $AppDir "launcher.v$LauncherVer"
    if (-not (Test-Path -LiteralPath $LauncherExe) -or -not (Test-Path -LiteralPath $stamp)) {
        Save-AppIco $ico
        # русский текст передаём компилятору как \uXXXX, чтобы не зависеть от кодировки
        $src = [regex]::Replace($LauncherSource, '[^\x00-\x7F]', { param($m) '\u{0:x4}' -f [int][char]$m.Value })
        $prov = New-Object Microsoft.CSharp.CSharpCodeProvider
        $par = New-Object System.CodeDom.Compiler.CompilerParameters
        $par.GenerateExecutable = $true
        $par.OutputAssembly = $LauncherExe
        $par.CompilerOptions = "/target:winexe /optimize+ /win32icon:`"$ico`""
        [void]$par.ReferencedAssemblies.Add('System.dll')
        [void]$par.ReferencedAssemblies.Add('System.Windows.Forms.dll')
        $res = $prov.CompileAssemblyFromSource($par, $src)
        if ($res.Errors.HasErrors) { return }
        Get-ChildItem -LiteralPath $AppDir -Filter 'launcher.v*' | Remove-Item -Force
        New-Item -ItemType File -Force -Path $stamp | Out-Null
    }

    # ярлыки создаём один раз; если пользователь удалит ярлык, заново не появится
    if (-not $script:settings.ShortcutsDone -and (Test-Path -LiteralPath $LauncherExe)) {
        $sh = New-Object -ComObject WScript.Shell
        $places = @(
            [Environment]::GetFolderPath('Desktop'),
            [Environment]::GetFolderPath('Programs')
        )
        foreach ($dir in $places) {
            $lnk = $sh.CreateShortcut((Join-Path $dir 'Анализатор диска.lnk'))
            $lnk.TargetPath = $LauncherExe
            $lnk.WorkingDirectory = $AppDir
            $lnk.IconLocation = "$LauncherExe,0"
            $lnk.Description = 'Показывает, что занимает место на диске'
            $lnk.Save()
        }
        $script:settings.ShortcutsDone = $true
        Save-Settings
        $lblStatus.ForeColor = $C.Green
        $lblStatus.Text = 'На рабочем столе появился ярлык «Анализатор диска» — запускай через него: без консоли и лишних окон.'
    }
}

# Запустить программу заново (через запускатор, если он есть)
function Start-App([bool]$admin) {
    $path = $env:APP_PATH
    $q = $path.Replace("'", "''")
    $cmd = "`$env:APP_PATH='$q'; iex ([IO.File]::ReadAllText(`$env:APP_PATH))"
    $psArgs = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command `"$cmd`""
    if ($admin) {
        Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $psArgs -ErrorAction Stop
    } elseif (-not $script:isAdmin -and (Test-Path -LiteralPath $LauncherExe)) {
        Start-Process -FilePath $LauncherExe
    } else {
        Start-Process powershell.exe -WindowStyle Hidden -ArgumentList $psArgs
    }
}

function Restart-AsAdmin {
    if ($script:scanning) {
        Show-Message 'Дождись окончания сканирования или останови его.' 'Перезапуск' 'info' | Out-Null
        return
    }
    try { Start-App $true } catch { return }   # пользователь нажал «Нет» в запросе Windows
    $form.Close()
}

function Safe([scriptblock]$block) {
    try { & $block }
    catch {
        if ($script:scanning) { Set-Busy $false }
        Show-Error $_
    }
}

# ---------------------------------------------------------------------
#  События
# ---------------------------------------------------------------------
$lb.add_SelectedIndexChanged({
    if ($script:suppress -or -not $this.SelectedItem) { return }
    if ($script:scanning) {
        $script:suppress = $true
        for ($j = 0; $j -lt $this.Items.Count; $j++) { if ($this.Items[$j].Path -eq $script:sel) { $this.SelectedIndex = $j; break } }
        $script:suppress = $false
        return
    }
    $script:sel = $this.SelectedItem.Path
    Safe { Refresh-Main }
})
$lb.add_DoubleClick({
    if ($script:scanning -or -not $this.SelectedItem) { return }
    $p = $this.SelectedItem.Path
    if (-not $script:results.ContainsKey($p)) { Safe { Start-Scan $p } }
})

$btnScan.add_Click({
    if ($script:scanning) { $script:cancel = $true; if ($script:scanShared) { $script:scanShared.Cancel = $true }; return }
    Safe { Start-Scan $script:sel }
})

$icoUp.add_Click({ if (Icon-On $this) { Safe { Go-Up } } })
$icoReport.add_Click({ if (Icon-On $this) { Safe { Export-Report } } })
$icoExplore.add_Click({
    if (-not (Icon-On $this)) { return }
    $S = Get-Current
    if ($S -and $script:view -eq 'folders') { Open-InExplorer $S.Current } else { Open-InExplorer $script:sel }
})

$icoAddDir.add_Click({
    if ($script:scanning) { return }
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Выбери папку для анализа'
    $dlg.ShowNewFolderButton = $false
    if ($dlg.ShowDialog($form) -eq 'OK') {
        $p = $dlg.SelectedPath
        if (-not $script:extraFolders.Contains($p)) { $script:extraFolders.Add($p) }
        $script:sel = $p
        Refresh-Sidebar
        Safe { Start-Scan $p }
    }
})
$icoReload.add_Click({ if (-not $script:scanning) { Refresh-Sidebar; Safe { Refresh-Main } } })

$icoClean.add_Click({ Start-Process cleanmgr.exe -ArgumentList '/d C' })
$btnCleanmgr.add_Click({ Start-Process cleanmgr.exe -ArgumentList '/d C' })
$icoSettings.add_Click({ Safe { Show-Settings } })
$icoSettings.add_MouseLeave({ if ($script:update) { $this.ForeColor = $C.Accent } })
$icoInfo.add_Click({ Safe { Show-About } })

$lvFolders.add_DoubleClick({ Safe { Open-Selected } })
$lvFolders.add_KeyDown({
    if ($_.KeyCode -eq 'Enter') { Safe { Open-Selected }; $_.Handled = $true }
    if ($_.KeyCode -eq 'Back')  { Safe { Go-Up };          $_.Handled = $true }
})
$lvFiles.add_DoubleClick({
    if ($lvFiles.SelectedItems.Count) { Open-InExplorer $lvFiles.SelectedItems[0].Tag.Path -Select }
})
$lvDuplicates.add_DoubleClick({
    if ($lvDuplicates.SelectedItems.Count) { Open-InExplorer $lvDuplicates.SelectedItems[0].Tag.Path -Select }
})

$menu.add_Opening({
    $lv = $menu.SourceControl
    if (-not $lv -or $lv.SelectedItems.Count -eq 0) { $_.Cancel = $true }
})
$miOpen.add_Click({
    $lv = $menu.SourceControl
    $t = $lv.SelectedItems[0].Tag
    if ($t.File) { Open-InExplorer $t.Path -Select }
    elseif ($t.Path) { Open-InExplorer $t.Path }
    else { $S = Get-Current; if ($S) { Open-InExplorer $S.Current } }
})
$miCopy.add_Click({
    $lv = $menu.SourceControl
    $p = $lv.SelectedItems[0].Tag.Path
    if (-not $p) { $S = Get-Current; if ($S) { $p = $S.Current } }
    if ($p) { [System.Windows.Forms.Clipboard]::SetText($p) }
})

$txtSearch.add_TextChanged({ if (-not $script:scanning) { Safe { Refresh-Main } } })
$txtSearch.add_KeyDown({
    if ($_.KeyCode -eq 'Escape') { $this.Text = ''; $_.SuppressKeyPress = $true }
    if ($_.KeyCode -eq 'Enter')  { $_.SuppressKeyPress = $true }
})

$form.add_KeyDown({
    if ($_.KeyCode -eq 'F5') {
        if (-not $script:scanning) { Safe { Start-Scan $script:sel } }
        $_.Handled = $true
    }
    elseif ($_.Control -and $_.KeyCode -eq 'S') { Safe { Export-Report }; $_.SuppressKeyPress = $true }
    elseif ($_.Control -and $_.KeyCode -eq 'F') { $txtSearch.Focus() | Out-Null; $txtSearch.SelectAll(); $_.SuppressKeyPress = $true }
    elseif ($_.Control -and $_.KeyCode -eq 'B') {
        $side.Visible = -not $side.Visible
        $sideLine.Visible = $side.Visible
        $_.SuppressKeyPress = $true
    }
})

$form.add_FormClosing({ $script:cancel = $true; if ($script:scanShared) { $script:scanShared.Cancel = $true } })
$form.add_Shown({
    if ($script:settings.AutoUpdate) { Start-UpdateCheck $true }
    try { Unblock-File -LiteralPath $env:APP_PATH } catch {}   # чтобы Windows больше не спрашивала про скачанный файл
    $this.BeginInvoke([Action]{ try { Install-Launcher } catch {} }) | Out-Null
    Layout-Topbar
    Center-Empty
    $lblHint.Location = Pt ($sideFoot.ClientSize.Width - $lblHint.Width - (Px 14)) (Px 8)
    $btnCleanmgr.Location = Pt ($tipsHead.ClientSize.Width - $btnCleanmgr.Width - (Px 10)) (Px 10)
    $lb.Focus() | Out-Null
})

# ---------------------------------------------------------------------
#  Запуск
# ---------------------------------------------------------------------
Refresh-Sidebar
Refresh-Main
try {
    [System.Windows.Forms.Application]::Run($form)
} catch {
    Show-Error $_
}
