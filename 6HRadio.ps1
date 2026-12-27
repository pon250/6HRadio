############################
#  6HRadio
#  An Internet Radio Player Built in Just 6 Hours
#  Version 0.6.1
#  https://pon250.blogspot.com/
############################
# --- Settings ---
$Recent_Row     = 9
$max_Recent     = 10
$win_width      = 500
$Initial_Volume = 75
$fontsize       = 1.2
$frontscreen    = 0
$art_scale      = 3.0

Add-Type -AssemblyName System.Windows.Forms, System.Drawing, PresentationCore

Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public static class DpiHelper {
    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();
}
"@
[DpiHelper]::SetProcessDPIAware() | Out-Null

$scriptName = [System.IO.Path]::GetFileNameWithoutExtension($MyInvocation.MyCommand.Path)
if ([string]::IsNullOrWhiteSpace($scriptName)) { $scriptName = "6HRadio" }

$className = "HRadioForm_" + [Guid]::NewGuid().ToString("N")
$code = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using System.Windows.Media;

public class $className : Form {
    private readonly string[] urls = new string[0];
    private readonly MediaPlayer player = new MediaPlayer();
    private readonly Panel artBox = new Panel();
    private readonly Label nowLabel = new Label();
    private readonly Button playPauseBtn = new Button();
    private readonly Button nextBtn = new Button();
    private readonly Label streamLabel = new Label();
    private readonly ListBox recentBox = new ListBox();
    private readonly TrackBar volBar = new TrackBar();
    private readonly Label volLabel = new Label();
    private readonly System.Windows.Forms.Timer watchTimer = new System.Windows.Forms.Timer();

    private string baseWindowTitle = "6HRadio";
    private int index = 0;
    private string lastTrack = "";
    private TimeSpan lastPos = TimeSpan.Zero;
    private int stalledTicks = 0;
    private int failCount = 0;
    private int relayGen = 0;
    private int artGen = 0;
    private bool isPaused = false;
    private int maxRecent = 10;
    private float fScale = 1.0f;
    private Image currentArtwork = null;
    private TcpListener listener;
    private HttpWebRequest activeReq;

    public $className(string listPath, string scriptName, int recentRows, int maxRecentCount, int baseWidth, int defaultVolume, double fontScale, int frontScreen, double artScale) {
        try {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        } catch { }

        double scale = 1.0;
        using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) {
            scale = g.DpiX / 96.0;
        }
        fScale = (float)Math.Max(0.7, Math.Min(2.5, fontScale));
        double aScale = Math.Max(1.0, Math.Min(5.0, artScale));

        int padX = (int)Math.Round(8 * scale);
        int padY = (int)Math.Round(6 * scale);
        int width = (int)Math.Round(baseWidth * scale);
        maxRecent = Math.Max(1, maxRecentCount);
        int clampedVol = Math.Max(0, Math.Min(100, defaultVolume));

        Font nowFont = new Font("Segoe UI", 9.5f * fScale, System.Drawing.FontStyle.Bold);
        Font subFont = new Font("Segoe UI", 8.5f * fScale);
        Font listFont = new Font("Segoe UI", 9.0f * fScale);

        baseWindowTitle = (scriptName == null || scriptName.Trim().Length == 0) ? "6HRadio" : scriptName.Trim();
        if (File.Exists(listPath)) {
            try {
                string[] rawLines = File.ReadAllLines(listPath, Encoding.UTF8);
                if (rawLines.Length > 0) {
                    Match tm = Regex.Match(rawLines[0].Trim(), @"^#\s*(?:title|playlist)\s*:\s*(.+)$", RegexOptions.IgnoreCase);
                    if (tm.Success && tm.Groups[1].Value.Trim().Length > 0) {
                        baseWindowTitle = tm.Groups[1].Value.Trim();
                    }
                }
                urls = rawLines
                    .Select(line => line.Trim())
                    .Where(line => line.Length > 0 && !line.StartsWith("#"))
                    .ToArray();
            } catch (Exception ex) {
                streamLabel.Text = "Load error: " + ex.Message;
            }
        }

        Text = baseWindowTitle;
        TopMost = (frontScreen != 0);
        FormBorderStyle = FormBorderStyle.FixedToolWindow;

        // --- Top section: artwork on the left, track info and controls on the right ---
        int baseArtSize = Math.Max((int)Math.Round(36 * scale), (int)Math.Round((double)(nowFont.Height * 3)));
        int artSize = (int)Math.Round(baseArtSize * aScale);
        int btnDiam = (int)Math.Round(38.0 * scale * Math.Max(1.0f, fScale * 0.9f));
        int btnRowH = btnDiam + padY * 2;
        int nowHeight = Math.Max((int)Math.Round((double)(nowFont.Height * 3 + padY * 2 + btnRowH)), artSize + padY * 2);

        Panel topPanel = new Panel();
        topPanel.Dock = DockStyle.Top;
        topPanel.Height = nowHeight;

        Panel artHost = new Panel();
        artHost.Width = artSize + padX;
        artHost.Dock = DockStyle.Left;

        artBox.Size = new Size(artSize, artSize);
        artBox.Location = new Point(padX, Math.Max(0, (nowHeight - artSize) / 2));
        artBox.BackColor = System.Drawing.Color.FromArgb(238, 240, 243);
        artBox.Paint += OnPaintArtwork;
        artHost.Controls.Add(artBox);

        Panel rightArea = new Panel();
        rightArea.Dock = DockStyle.Fill;
        rightArea.Padding = new Padding(padX / 2, padY, padX, padY);

        Panel btnRow = new Panel();
        btnRow.Dock = DockStyle.Bottom;
        btnRow.Height = btnRowH;

        playPauseBtn.Size = new Size(btnDiam, btnDiam);
        playPauseBtn.FlatStyle = FlatStyle.Flat;
        playPauseBtn.FlatAppearance.BorderSize = 0;
        playPauseBtn.BackColor = this.BackColor;
        playPauseBtn.TabStop = false;
        playPauseBtn.Cursor = Cursors.Hand;
        playPauseBtn.Paint += OnPaintPlayPause;
        playPauseBtn.Click += delegate { TogglePause(); };

        nextBtn.Size = new Size(btnDiam, btnDiam);
        nextBtn.FlatStyle = FlatStyle.Flat;
        nextBtn.FlatAppearance.BorderSize = 0;
        nextBtn.BackColor = this.BackColor;
        nextBtn.TabStop = false;
        nextBtn.Cursor = Cursors.Hand;
        nextBtn.Paint += OnPaintNext;
        nextBtn.Click += delegate {
            failCount = 0;
            isPaused = false;
            playPauseBtn.Invalidate();
            SwitchNext();
        };

        // Center the play and next buttons with spacing.
        btnRow.Controls.Add(playPauseBtn);
        btnRow.Controls.Add(nextBtn);
        btnRow.Resize += delegate {
            int gap = Math.Max((int)Math.Round(18.0 * scale), btnRow.ClientSize.Width / 8);
            int totalW = btnDiam * 2 + gap;
            int startX = Math.Max(0, (btnRow.ClientSize.Width - totalW) / 2);
            int y = Math.Max(0, (btnRow.ClientSize.Height - btnDiam) / 2);
            playPauseBtn.Location = new Point(startX, y);
            nextBtn.Location = new Point(startX + btnDiam + gap, y);
        };

        nowLabel.Dock = DockStyle.Fill;
        nowLabel.AutoSize = false;
        nowLabel.Font = nowFont;
        nowLabel.Padding = new Padding(0, padY / 2, 0, padY / 2);
        nowLabel.AutoEllipsis = true;
        nowLabel.Text = "";

        rightArea.Controls.Add(nowLabel);
        rightArea.Controls.Add(btnRow);

        topPanel.Controls.Add(rightArea);
        topPanel.Controls.Add(artHost);

        // --- Stream URL row ---
        Panel urlPanel = new Panel();
        urlPanel.Dock = DockStyle.Top;
        int urlRowHeight = (int)Math.Round((double)(subFont.Height + padY + 4 * scale));
        urlPanel.Height = urlRowHeight;

        streamLabel.Dock = DockStyle.Fill;
        streamLabel.AutoSize = false;
        streamLabel.Font = subFont;
        streamLabel.Padding = new Padding(padX, (int)Math.Round(3.0 * scale), padX, 0);
        streamLabel.AutoEllipsis = true;
        streamLabel.ForeColor = System.Drawing.Color.DimGray;

        urlPanel.Controls.Add(streamLabel);

        // --- Recent tracks list ---
        recentBox.Dock = DockStyle.Top;
        recentBox.Font = listFont;
        recentBox.IntegralHeight = false;
        recentBox.ItemHeight = recentBox.Font.Height + (int)Math.Round(4.0 * scale);
        recentBox.Height = recentBox.ItemHeight * Math.Max(1, recentRows) + (int)Math.Round(6.0 * scale);

        // --- Volume control ---
        Panel volPanel = new Panel();
        volPanel.Dock = DockStyle.Bottom;
        int volHeight = (int)Math.Round(Math.Max(26.0 * scale, subFont.Height + 10.0 * scale));
        volPanel.Height = volHeight;
        volPanel.Padding = new Padding(padX, 0, padX, 0);

        Label volIcon = new Label();
        volIcon.Text = "Vol";
        volIcon.Font = subFont;
        volIcon.ForeColor = System.Drawing.Color.DimGray;
        volIcon.Width = (int)Math.Round(32.0 * scale * Math.Max(1.0f, fScale * 0.9f));
        volIcon.Dock = DockStyle.Left;
        volIcon.TextAlign = ContentAlignment.MiddleLeft;

        volLabel.Text = clampedVol + "%";
        volLabel.Font = subFont;
        volLabel.ForeColor = System.Drawing.Color.DimGray;
        volLabel.Width = (int)Math.Round(44.0 * scale * Math.Max(1.0f, fScale * 0.9f));
        volLabel.Dock = DockStyle.Right;
        volLabel.TextAlign = ContentAlignment.MiddleRight;

        volBar.Minimum = 0;
        volBar.Maximum = 100;
        volBar.TickStyle = TickStyle.None;
        volBar.AutoSize = false;
        volBar.Dock = DockStyle.Fill;
        volBar.TabStop = false;

        volPanel.Controls.Add(volBar);
        volPanel.Controls.Add(volIcon);
        volPanel.Controls.Add(volLabel);

        Controls.Add(recentBox);
        Controls.Add(urlPanel);
        Controls.Add(topPanel);
        Controls.Add(volPanel);

        int height = topPanel.Height + urlPanel.Height + recentBox.Height + volPanel.Height;
        ClientSize = new Size(width, height);

        // Recalculate button positions after the initial layout.
        btnRow.PerformLayout();
        int initGap = Math.Max((int)Math.Round(18.0 * scale), btnRow.ClientSize.Width / 8);
        int initTotalW = btnDiam * 2 + initGap;
        int initStartX = Math.Max(0, (btnRow.ClientSize.Width - initTotalW) / 2);
        int initY = Math.Max(0, (btnRow.ClientSize.Height - btnDiam) / 2);
        playPauseBtn.Location = new Point(initStartX, initY);
        nextBtn.Location = new Point(initStartX + btnDiam + initGap, initY);

        // Set the initial volume after layout to prevent it from resetting to zero.
        volBar.Value = clampedVol;
        volLabel.Text = clampedVol + "%";
        player.Volume = clampedVol / 100.0;
        volBar.ValueChanged += delegate {
            player.Volume = volBar.Value / 100.0;
            volLabel.Text = volBar.Value + "%";
        };

        if (!File.Exists(listPath)) {
            streamLabel.Text = "streams.txt not found";
            return;
        }
        if (urls.Length == 0) {
            streamLabel.Text = "streams.txt is empty";
            return;
        }

        player.MediaOpened += delegate { failCount = 0; };
        player.MediaFailed += delegate { if (!isPaused) HandleFailure(); };
        player.MediaEnded += delegate { if (!isPaused) HandleFailure(); };

        watchTimer.Interval = 2000;
        watchTimer.Tick += OnWatch;
        FormClosing += delegate {
            Hide();
            try { watchTimer.Stop(); } catch { }
            ThreadPool.QueueUserWorkItem(delegate { StopRelay(); });
            try {
                player.Stop();
                player.Close();
            } catch { }
            SetArtwork(null);
        };

        PlayCurrent();
        watchTimer.Start();
    }

    private void SetArtwork(Image img) {
        if (currentArtwork != null && !ReferenceEquals(currentArtwork, img)) {
            try { currentArtwork.Dispose(); } catch { }
        }
        currentArtwork = img;
        if (!IsDisposed) {
            try { artBox.Invalidate(); } catch { }
        }
    }

    private void OnPaintArtwork(object sender, PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(artBox.BackColor);

        int w = artBox.ClientSize.Width;
        int h = artBox.ClientSize.Height;

        if (currentArtwork != null) {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(currentArtwork, new Rectangle(0, 0, w, h));
        } else {
            // White placeholder for artwork that has not loaded yet.
            g.Clear(System.Drawing.Color.White);

            float boxSize = Math.Min(w, h);
            float mainSize = Math.Max(8f, boxSize * 0.15f * fScale);
            float subSize = Math.Max(6f, boxSize * 0.045f * fScale);
            RectangleF mainRect = new RectangleF(boxSize * 0.05f, h * 0.32f, w - boxSize * 0.10f, h * 0.24f);
            RectangleF subRect = new RectangleF(boxSize * 0.05f, h * 0.76f, w - boxSize * 0.10f, h * 0.12f);

            using (Font mainFont = new Font("Segoe UI", mainSize, System.Drawing.FontStyle.Bold))
            using (Font subFont = new Font("Segoe UI", subSize, System.Drawing.FontStyle.Regular))
            using (SolidBrush mainBrush = new SolidBrush(System.Drawing.Color.FromArgb(75, 86, 102)))
            using (SolidBrush subBrush = new SolidBrush(System.Drawing.Color.FromArgb(115, 124, 137)))
            using (StringFormat sf = new StringFormat()) {
                sf.Alignment = StringAlignment.Center;
                sf.LineAlignment = StringAlignment.Center;
                sf.FormatFlags = StringFormatFlags.NoWrap;

                // Shrink the main text when needed, keeping a margin on both sides.
                SizeF measured = g.MeasureString("STAY TUNED", mainFont);
                float maxWidth = mainRect.Width;
                if (measured.Width > maxWidth && measured.Width > 0) {
                    float fittedSize = mainSize * maxWidth / measured.Width * 0.92f;
                    using (Font fittedFont = new Font("Segoe UI", Math.Max(7f, fittedSize), System.Drawing.FontStyle.Bold)) {
                        g.DrawString("STAY TUNED", fittedFont, mainBrush, mainRect, sf);
                    }
                } else {
                    g.DrawString("STAY TUNED", mainFont, mainBrush, mainRect, sf);
                }
                g.DrawString("6HRadio", subFont, subBrush, subRect, sf);
            }
        }
    }

    private Image DownloadImageOrNull(string imgUrl) {
        if (string.IsNullOrWhiteSpace(imgUrl)) return null;
        try {
            HttpWebRequest imgReq = (HttpWebRequest)WebRequest.Create(imgUrl);
            imgReq.UserAgent = "6HRadio/1.0";
            imgReq.Timeout = 4000;
            imgReq.ReadWriteTimeout = 4000;
            using (HttpWebResponse imgRes = (HttpWebResponse)imgReq.GetResponse())
            using (Stream imgStream = imgRes.GetResponseStream())
            using (MemoryStream ms = new MemoryStream()) {
                imgStream.CopyTo(ms);
                ms.Position = 0;
                using (Image temp = Image.FromStream(ms)) {
                    return new Bitmap(temp);
                }
            }
        } catch {
            return null;
        }
    }

    private void FetchArtworkAsync(string track) {
        int currentArtGen = Interlocked.Increment(ref artGen);
        string clean = (track ?? "").Trim();
        if (clean.Length == 0) {
            try {
                BeginInvoke(new Action(delegate {
                    if (currentArtGen == artGen) {
                        SetArtwork(null);
                    }
                }));
            } catch { }
            return;
        }

        string query = Regex.Replace(clean, @"\s+", " ");
        ThreadPool.QueueUserWorkItem(delegate {
            Image downloaded = null;
            try {
                string searchUrl = "https://itunes.apple.com/search?media=music&entity=song&limit=1&term=" + Uri.EscapeDataString(query);
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(searchUrl);
                req.UserAgent = "6HRadio/1.0";
                req.Timeout = 4000;
                req.ReadWriteTimeout = 4000;

                string json = "";
                using (HttpWebResponse res = (HttpWebResponse)req.GetResponse())
                using (StreamReader sr = new StreamReader(res.GetResponseStream(), Encoding.UTF8)) {
                    json = sr.ReadToEnd();
                }

                Match m = Regex.Match(json, @"""artworkUrl100""\s*:\s*""([^""]+)""", RegexOptions.IgnoreCase);
                if (!m.Success) {
                    m = Regex.Match(json, @"""artworkUrl60""\s*:\s*""([^""]+)""", RegexOptions.IgnoreCase);
                }

                if (m.Success && currentArtGen == artGen) {
                    string baseArtUrl = m.Groups[1].Value.Replace(@"\/", "/");
                    string art300Url = Regex.Replace(baseArtUrl, @"/\d+x\d+bb", "/300x300bb");

                    if (art300Url != baseArtUrl) {
                        downloaded = DownloadImageOrNull(art300Url);
                    }
                    if (downloaded == null && currentArtGen == artGen) {
                        downloaded = DownloadImageOrNull(baseArtUrl);
                    }
                }
            } catch {
                downloaded = null;
            }

            try {
                BeginInvoke(new Action(delegate {
                    if (IsDisposed || currentArtGen != artGen) {
                        if (downloaded != null) {
                            try { downloaded.Dispose(); } catch { }
                        }
                        return;
                    }
                    SetArtwork(downloaded);
                }));
            } catch {
                if (downloaded != null) {
                    try { downloaded.Dispose(); } catch { }
                }
            }
        });
    }

    private void OnPaintPlayPause(object sender, PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(playPauseBtn.BackColor);

        int w = playPauseBtn.ClientSize.Width;
        int h = playPauseBtn.ClientSize.Height;
        float diam = Math.Max(14f, Math.Min((float)w, (float)h) - 2f);
        float cx = w / 2f;
        float cy = h / 2f;
        float left = cx - diam / 2f;
        float top = cy - diam / 2f;

        System.Drawing.Color circleColor = isPaused
            ? System.Drawing.Color.FromArgb(180, 83, 9)
            : System.Drawing.Color.FromArgb(15, 118, 110);

        using (SolidBrush circleBrush = new SolidBrush(circleColor)) {
            g.FillEllipse(circleBrush, left, top, diam, diam);
        }

        using (SolidBrush iconBrush = new SolidBrush(System.Drawing.Color.White)) {
            if (!isPaused) {
                float barW = Math.Max(2.2f, diam * 0.13f);
                float barH = Math.Max(7f, diam * 0.44f);
                float gap = Math.Max(2.2f, diam * 0.12f);
                float totalW = barW * 2f + gap;
                float startX = cx - totalW / 2f;
                float startY = cy - barH / 2f;
                g.FillRectangle(iconBrush, startX, startY, barW, barH);
                g.FillRectangle(iconBrush, startX + barW + gap, startY, barW, barH);
            } else {
                float triH = Math.Max(8f, diam * 0.48f);
                float triW = Math.Max(7f, diam * 0.44f);
                float startX = cx - triW * 0.42f;
                float startY = cy - triH / 2f;
                PointF[] tri = new PointF[] {
                    new PointF(startX, startY),
                    new PointF(startX, startY + triH),
                    new PointF(startX + triW, cy)
                };
                g.FillPolygon(iconBrush, tri);
            }
        }
    }

    private void OnPaintNext(object sender, PaintEventArgs e) {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(nextBtn.BackColor);

        int w = nextBtn.ClientSize.Width;
        int h = nextBtn.ClientSize.Height;
        float diam = Math.Max(14f, Math.Min((float)w, (float)h) - 2f);
        float cx = w / 2f;
        float cy = h / 2f;
        float left = cx - diam / 2f;
        float top = cy - diam / 2f;

        using (SolidBrush circleBrush = new SolidBrush(System.Drawing.Color.FromArgb(71, 85, 105))) {
            g.FillEllipse(circleBrush, left, top, diam, diam);
        }

        using (SolidBrush iconBrush = new SolidBrush(System.Drawing.Color.White)) {
            float triH = Math.Max(8f, diam * 0.42f);
            float triW = Math.Max(6f, diam * 0.34f);
            float barW = Math.Max(2.2f, diam * 0.11f);
            float gap = Math.Max(1.5f, diam * 0.06f);
            float totalW = triW + gap + barW;
            float startX = cx - totalW / 2f;
            float startY = cy - triH / 2f;

            PointF[] tri = new PointF[] {
                new PointF(startX, startY),
                new PointF(startX, startY + triH),
                new PointF(startX + triW, cy)
            };
            g.FillPolygon(iconBrush, tri);
            g.FillRectangle(iconBrush, startX + triW + gap, startY, barW, triH);
        }
    }

    private void TogglePause() {
        if (urls.Length == 0 || IsDisposed) return;
        if (!isPaused) {
            isPaused = true;
            playPauseBtn.Invalidate();
            watchTimer.Stop();
            StopRelay();
            try {
                player.Stop();
                player.Close();
            } catch { }
            Interlocked.Increment(ref artGen);
            SetArtwork(null);
            nowLabel.Text = "(Paused)";
        } else {
            isPaused = false;
            playPauseBtn.Invalidate();
            failCount = 0;
            PlayCurrent();
            watchTimer.Start();
        }
    }

    public void SwitchNext() {
        if (urls.Length == 0 || IsDisposed) return;
        index = (index + 1) % urls.Length;
        PlayCurrent();
    }

    public void SetVolume(int vol) {
        int clamped = Math.Max(0, Math.Min(100, vol));
        volBar.Value = clamped;
        volLabel.Text = clamped + "%";
        player.Volume = clamped / 100.0;
    }

    private void StopRelay() {
        relayGen++;
        try { if (activeReq != null) activeReq.Abort(); } catch { }
        activeReq = null;
        try { if (listener != null) listener.Stop(); } catch { }
        listener = null;
    }

    private void HandleFailure() {
        if (IsDisposed || urls.Length == 0 || isPaused) return;
        failCount++;
        if (failCount >= urls.Length * 2) {
            StopRelay();
            watchTimer.Stop();
            streamLabel.Text = "Stopped: all URLs failed";
            nowLabel.Text = "";
            Interlocked.Increment(ref artGen);
            SetArtwork(null);
            return;
        }
        SwitchNext();
    }

    private void PlayCurrent() {
        if (IsDisposed || urls.Length == 0 || isPaused) return;
        StopRelay();

        string url = urls[index];
        nowLabel.Text = "";
        lastTrack = "";
        stalledTicks = 0;
        lastPos = TimeSpan.Zero;
        Interlocked.Increment(ref artGen);
        SetArtwork(null);
        this.Text = baseWindowTitle;

        Uri uri;
        if (!Uri.TryCreate(url, UriKind.Absolute, out uri) ||
            (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps)) {
            streamLabel.Text = "Invalid URL: " + url;
            HandleFailure();
            return;
        }

        int port;
        try {
            listener = new TcpListener(IPAddress.Loopback, 0);
            listener.Start(1);
            port = ((IPEndPoint)listener.LocalEndpoint).Port;
        } catch {
            HandleFailure();
            return;
        }

        int gen = relayGen;
        TcpListener currentListener = listener;
        ThreadPool.QueueUserWorkItem(delegate { RelayLoop(currentListener, url, gen); });

        streamLabel.Text = "URL " + (index + 1) + "/" + urls.Length + " : " + url;
        try {
            player.Stop();
            player.Close();
            player.Open(new Uri("http://127.0.0.1:" + port + "/stream.mp3"));
            player.Play();
        } catch {
            HandleFailure();
        }
    }

    private void OnWatch(object sender, EventArgs e) {
        if (IsDisposed || isPaused) return;
        try {
            TimeSpan pos = player.Position;
            if (pos == lastPos) {
                stalledTicks++;
                if (stalledTicks >= 6) HandleFailure();
            } else {
                stalledTicks = 0;
                failCount = 0;
                lastPos = pos;
            }
        } catch {
            HandleFailure();
        }
    }

    private static string FormatThreeLines(string track) {
        string normalized = Regex.Replace(track, @"\s+[-\u2013\u2014]\s+", "\n");
        string[] parts = normalized.Split(new[] { '\n' }, 3, StringSplitOptions.None)
            .Select(p => p.Trim())
            .Where(p => p.Length > 0)
            .ToArray();
        return string.Join(Environment.NewLine, parts);
    }

    private void UpdateTrack(string track, int gen) {
        if (gen != relayGen || IsDisposed || isPaused) return;
        string clean = (track ?? "").Trim();
        try {
            BeginInvoke(new Action(delegate {
                if (gen != relayGen || IsDisposed || isPaused) return;
                if (clean.Length == 0) {
                    nowLabel.Text = "";
                    Interlocked.Increment(ref artGen);
                    SetArtwork(null);
                    return;
                }
                if (clean == lastTrack) return;
                if (lastTrack.Length > 0) {
                    recentBox.Items.Insert(0, DateTime.Now.ToString("HH:mm") + "  " + lastTrack);
                    while (recentBox.Items.Count > maxRecent) recentBox.Items.RemoveAt(recentBox.Items.Count - 1);
                }
                lastTrack = clean;
                nowLabel.Text = FormatThreeLines(clean);
                FetchArtworkAsync(clean);
            }));
        } catch { }
    }

    private static string ReadHttpHeader(NetworkStream ns) {
        StringBuilder sb = new StringBuilder();
        byte[] one = new byte[1];
        while (sb.Length < 8192) {
            int n = ns.Read(one, 0, 1);
            if (n <= 0) break;
            sb.Append((char)one[0]);
            if (sb.Length >= 4 && sb.ToString(sb.Length - 4, 4) == "\r\n\r\n") break;
        }
        return sb.ToString();
    }

    private void RelayLoop(TcpListener tcp, string url, int gen) {
        try {
            using (TcpClient client = tcp.AcceptTcpClient())
            using (NetworkStream outStream = client.GetStream()) {
                string reqHeader = ReadHttpHeader(outStream);
                if (gen != relayGen) return;

                if (reqHeader.StartsWith("HEAD ", StringComparison.OrdinalIgnoreCase)) {
                    byte[] head = Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Type: audio/mpeg\r\nConnection: close\r\n\r\n");
                    outStream.Write(head, 0, head.Length);
                    outStream.Flush();
                    if (gen == relayGen) {
                        ThreadPool.QueueUserWorkItem(delegate { RelayLoop(tcp, url, gen); });
                    }
                    return;
                }

                HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
                req.Headers.Add("Icy-MetaData", "1");
                req.UserAgent = "WinBuiltinRadio/1.0";
                req.Timeout = 8000;
                req.ReadWriteTimeout = 8000;
                activeReq = req;
                using (HttpWebResponse res = (HttpWebResponse)req.GetResponse())
                using (Stream inStream = res.GetResponseStream()) {
                    if (inStream == null || gen != relayGen) return;
                    string ctype = string.IsNullOrEmpty(res.ContentType) ? "audio/mpeg" : res.ContentType;
                    byte[] respHeader = Encoding.ASCII.GetBytes(
                        "HTTP/1.1 200 OK\r\nContent-Type: " + ctype + "\r\nCache-Control: no-cache\r\nConnection: close\r\n\r\n");
                    outStream.Write(respHeader, 0, respHeader.Length);
                    outStream.Flush();
                    int metaint = 0;
                    int.TryParse(res.Headers["icy-metaint"], out metaint);
                    byte[] buf = new byte[4096];
                    if (metaint <= 0) {
                        UpdateTrack("", gen);
                        while (gen == relayGen) {
                            int n = inStream.Read(buf, 0, buf.Length);
                            if (n <= 0) break;
                            outStream.Write(buf, 0, n);
                        }
                        return;
                    }
                    while (gen == relayGen) {
                        int rem = metaint;
                        while (rem > 0 && gen == relayGen) {
                            int n = inStream.Read(buf, 0, Math.Min(rem, buf.Length));
                            if (n <= 0) return;
                            outStream.Write(buf, 0, n);
                            rem -= n;
                        }
                        int lenByte = inStream.ReadByte();
                        if (lenByte < 0) return;
                        int metaLen = lenByte * 16;
                        if (metaLen == 0) continue;
                        byte[] metaBuf = new byte[metaLen];
                        int got = 0;
                        while (got < metaLen) {
                            int n = inStream.Read(metaBuf, got, metaLen - got);
                            if (n <= 0) return;
                            got += n;
                        }
                        string raw = Encoding.UTF8.GetString(metaBuf).TrimEnd('\0');
                        Match m = Regex.Match(raw, "StreamTitle='([^']*)'");
                        UpdateTrack(m.Success ? m.Groups[1].Value : "", gen);
                    }
                }
            }
        } catch {
            UpdateTrack("", gen);
        }
    }
}
"@

$mutex = $null
try {
    Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing, PresentationCore, WindowsBase -TypeDefinition $code -ErrorAction Stop
    $createdNew = $false
    $mutex = [System.Threading.Mutex]::new($true, "Local\" + $scriptName + "_MiniPlayer", [ref]$createdNew)
    if (-not $createdNew) { return }
    $listPath = Join-Path -Path $PSScriptRoot -ChildPath "streams.txt"
    $form = New-Object $className -ArgumentList $listPath, $scriptName, $Recent_Row, $max_Recent, $win_width, $Initial_Volume, $fontsize, $frontscreen, $art_scale

    $form.Add_Shown({
        $form.SetVolume($Initial_Volume)
        $form.Visible = $true
        $form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
        $form.Activate()
    })
    $form.Add_FormClosed({
        [System.Environment]::Exit(0)
    })
    [System.Windows.Forms.Application]::Run($form)
} catch {
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, $scriptName) | Out-Null
} finally {
    if ($null -ne $mutex) {
        try { $mutex.ReleaseMutex() } catch { }
        $mutex.Dispose()
    }
}
