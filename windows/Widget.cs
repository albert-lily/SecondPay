using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Globalization;
using System.IO;
using System.Reflection;

using System.Windows.Forms;

[assembly: AssemblyTitle("SecondPay")]
[assembly: AssemblyProduct("SecondPay")]
[assembly: AssemblyVersion("1.2.0.0")]

namespace SecondPay
{
    internal sealed class Widget : Form
    {
        readonly State state;
        readonly string file;
        readonly Image sky;
        readonly float scale;
        readonly NotifyIcon tray;
        readonly ContextMenuStrip menu = new ContextMenuStrip();
        readonly System.Windows.Forms.Timer tick = new System.Windows.Forms.Timer();
        readonly ToolTip tip = new ToolTip();
        readonly Color lilac = Color.FromArgb(225, 220, 255), gold = Color.FromArgb(255, 216, 131);
        readonly Color white = Color.White;
        bool moving, errorShown;
        Point offset;
        string hover = "";
        internal DateTime? Preview = null;

        public Widget(State data, string path)
        {
            state = data;
            file = path;
            Text = "秒薪";
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            ShowInTaskbar = false;
            DoubleBuffered = true;
            TopMost = state.Pinned;
            AutoScaleMode = AutoScaleMode.None;
            Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            using (var g = CreateGraphics()) scale = g.DpiX / 96f;
            ClientSize = new Size((int)Math.Round(332 * scale), (int)Math.Round(218 * scale));
            using (var outline = Round(0, 0, Width, Height, 22 * scale)) Region = new Region(outline);
            using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("sky.png"))
            using (var source = Image.FromStream(stream)) sky = new Bitmap(source);

            Location = new Point(data.X, data.Y);
            if (!state.Positioned || !Screen.FromRectangle(Bounds).WorkingArea.Contains(Bounds)) Home();
            menu.Opening += delegate { Populate(); };
            ContextMenuStrip = menu;
            tray = new NotifyIcon { Icon = Icon, Text = "秒薪 · 双击显示，右键设置", ContextMenuStrip = menu, Visible = true };
            tray.MouseDoubleClick += delegate { Reveal(); };
            tick.Interval = 1000;
            tick.Tick += delegate { Invalidate(); };
            tick.Start();
        }

        void Home()
        {
            var area = Screen.PrimaryScreen.WorkingArea;
            Location = new Point(area.Right - Width - 24, area.Top + 24);
        }
        void Reveal()
        {
            if (!Screen.FromRectangle(Bounds).WorkingArea.IntersectsWith(Bounds)) Home();
            Show();
            WindowState = FormWindowState.Normal;
            BringToFront();
            Activate();
        }
        void Save()
        {
            state.X = Left; state.Y = Top; state.Positioned = true;
            try { state.Save(file); }
            catch (Exception e)
            {
                if (!errorShown) MessageBox.Show("未能保存设置。\n" + e.Message, "秒薪");
                errorShown = true;
            }
        }
        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            tick.Stop();
            if (!state.Pay.Automatic && !state.Paused) state.Toggle(DateTime.UtcNow);
            Save();
            tray.Visible = false;
            base.OnFormClosing(e);
        }
        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                tray.Dispose(); tick.Dispose(); menu.Dispose(); tip.Dispose(); sky.Dispose();
            }
            base.Dispose(disposing);
        }
        void Edit()
        {
            using (var settings = new Settings(state))
            {
                if (settings.ShowDialog(this) != DialogResult.OK) return;
                var plan = settings.Read();
                if (plan.Error() != null) { MessageBox.Show(plan.Error(), Text); return; }
                state.Begin(plan, DateTime.UtcNow);
                Save(); Invalidate();
            }
        }
        void Pin() { TopMost = state.Pinned = !state.Pinned; Save(); Invalidate(); }
        void Mask() { state.Hidden = !state.Hidden; Save(); Invalidate(); }
        void Toggle() { state.Toggle(DateTime.UtcNow); Save(); Invalidate(); }
        void Populate()
        {
            while (menu.Items.Count > 0) menu.Items[0].Dispose();
            menu.Items.Add("显示挂件", null, delegate { Reveal(); });
            menu.Items.Add("移到屏幕右上角", null, delegate { Home(); Save(); Reveal(); });
            menu.Items.Add(state.Pinned ? "取消置顶" : "始终置顶", null, delegate { Pin(); });
            menu.Items.Add(state.Hidden ? "显示金额" : "隐藏金额", null, delegate { Mask(); });
            menu.Items.Add("薪资设置…", null, delegate { Edit(); });
            if (!state.Pay.Automatic)
            {
                if (state.At(DateTime.UtcNow).Status != "已完成")
                    menu.Items.Add(state.Paused ? "继续计时" : "暂停计时", null, delegate { Toggle(); });
                menu.Items.Add("重置计时…", null, delegate {
                    if (MessageBox.Show("清空累计金额并重新计时？", Text, MessageBoxButtons.OKCancel) == DialogResult.OK)
                    { state.Begin(state.Pay, DateTime.UtcNow); Save(); Invalidate(); }
                });
            }
            menu.Items.Add(new ToolStripSeparator());
            menu.Items.Add("退出秒薪", null, delegate { Close(); });
        }
        string ActionAt(Point location)
        {
            float x = location.X / scale, y = location.Y / scale;
            if (y < 44 && x >= 207) return x < 238 ? "隐藏或显示金额" : x < 267 ? "切换置顶" : "薪资设置";
            if (x < 234 && y >= 91 && y <= 121 && !state.Hidden) return "切换秒薪、分薪、时薪";
            if (!state.Pay.Automatic && x > 251 && y > 134) return "暂停或继续";
            return "";
        }
        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;
            switch (ActionAt(e.Location))
            {
                case "隐藏或显示金额": Mask(); break;
                case "切换置顶": Pin(); break;
                case "薪资设置": Edit(); break;
                case "切换秒薪、分薪、时薪": state.RateIndex = (state.RateIndex + 1) % 3; Save(); Invalidate(); break;
                case "暂停或继续": Toggle(); break;
                default: offset = e.Location; moving = true; Capture = true; break;
            }
        }
        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            if (moving && e.Button == MouseButtons.Left)
            {
                Location = new Point(Cursor.Position.X - offset.X, Cursor.Position.Y - offset.Y);
                return;
            }
            var action = ActionAt(e.Location);
            if (action != hover)
            {
                hover = action;
                Cursor = action == "" ? Cursors.Default : Cursors.Hand;
                tip.SetToolTip(this, action);
            }
        }
        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (moving) { moving = false; Capture = false; Save(); }
        }
        static GraphicsPath Round(float x, float y, float w, float h, float r)
        {
            var p = new GraphicsPath();
            float d = 2 * Math.Min(r, Math.Min(w, h) / 2);
            p.AddArc(x, y, d, d, 180, 90); p.AddArc(x+w-d, y, d, d, 270, 90);
            p.AddArc(x+w-d, y+h-d, d, d, 0, 90); p.AddArc(x, y+h-d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }
        static void LabelAt(Graphics g, string text, float x, float y, float width, float size, Color color,
            bool bold = false, bool right = false, bool numeric = false)
        {
            var family = numeric ? "Segoe UI" : "Microsoft YaHei UI";
            using (var brush = new SolidBrush(color))
            using (var fmt = new StringFormat(StringFormat.GenericTypographic))
            {
                fmt.FormatFlags |= StringFormatFlags.NoWrap;
                fmt.Alignment = right ? StringAlignment.Far : StringAlignment.Near;
                fmt.LineAlignment = StringAlignment.Center;
                for (;; size -= 0.5f)
                {
                    using (var f = new Font(family, size, bold ? FontStyle.Bold : FontStyle.Regular, GraphicsUnit.Pixel))
                    {
                        if (size > 8 && g.MeasureString(text, f, 2000, fmt).Width > width) continue;
                        g.DrawString(text, f, brush, new RectangleF(x, y-size, width, size*2), fmt);
                        return;
                    }
                }
            }
        }
        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.ScaleTransform(scale, scale);
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.DrawImage(sky, 0, 0, 332, 218);
            var p = state.Pay;
            var v = state.At(Preview ?? DateTime.UtcNow);
            var culture = CultureInfo.InvariantCulture;
            using (var dot = new SolidBrush(v.Status == "计薪中" ? Color.FromArgb(119,239,211) : gold))
                g.FillEllipse(dot, 19, 22, 7, 7);
            LabelAt(g, p.Automatic ? "今日已赚" : "本次已赚", 32, 25, 56, 12, white, true);
            LabelAt(g, (state.Demo ? "示例 · " : "") + v.Status, 91, 25, 105, 11, lilac);
            using (var pen = new Pen(white, 1.6f))
            {
                g.DrawBezier(pen, 215, 25, 219, 18, 227, 18, 231, 25);
                g.DrawBezier(pen, 215, 25, 219, 32, 227, 32, 231, 25);
                g.FillEllipse(Brushes.White, 221, 23, 4, 4);
                if (state.Hidden) g.DrawLine(pen, 215, 18, 231, 32);
                pen.Color = state.Pinned ? gold : white;
                var pin = new Point[] { new Point(247,18), new Point(257,18), new Point(255,21),
                    new Point(255,25), new Point(258,28), new Point(246,28), new Point(249,25), new Point(249,21) };
                if (state.Pinned) { using(var b = new SolidBrush(gold)) g.FillPolygon(b,pin); }
                else g.DrawPolygon(pen, pin);
                g.DrawLine(pen, 252, 28, 252, 33);
            }
            using (var bg = new SolidBrush(Color.FromArgb(48, white)))
            using (var shape = Round(269, 12, 45, 26, 13)) g.FillPath(bg, shape);
            LabelAt(g, "设置", 279, 25, 30, 12, white, true);
            LabelAt(g, "¥", 19, 73, 20, 25, gold, true, false, true);
            LabelAt(g, state.Hidden ? "••••••" : v.Earned.ToString("N2", culture), 40, 65, 183, 43, white, true, false, true);
            var rate = p.Rate * new[] { 1, 60, 3600 }[state.RateIndex];
            var rateText = rate.ToString(rate < 0.0001m ? "F7" : state.RateIndex == 0 ? "F4" : "F2", culture);
            string line = "日薪 ¥" + p.Total.ToString("N2", culture) + "  ·  ¥" + rateText +
                          "/" + new[] { "秒", "分钟", "小时" }[state.RateIndex] + "  ⇄";
            LabelAt(g, state.Hidden ? "金额已隐藏" : line, 19, 106, 207, 13, lilac, true);
            LabelAt(g, "开始", 19, 155, 28, 12, lilac);
            LabelAt(g, p.Automatic ? Plan.HM(p.Start) : Plan.Beijing(state.Origin).ToString("HH:mm:ss", culture),
                    48, 155, 58, 13, white, true, false, true);
            LabelAt(g, "北京时间", 112, 155, 54, 12, lilac);
            LabelAt(g, v.Now.ToString("HH:mm:ss", culture), 166, 155, 62, 13, white, true, false, true);
            if (p.Automatic)
            {
                LabelAt(g, "下班", 246, 155, 28, 12, lilac);
                LabelAt(g, Plan.HM(p.End), 275, 155, 38, 13, white, true, true, true);
            }
            else LabelAt(g, v.Status == "已完成" ? "完成" : state.Paused ? "继续" : "暂停", 262, 155, 51, 13, gold, true, true);
            using (var track = Round(19, 170, 294, 6, 3))
            using (var fade = new SolidBrush(Color.FromArgb(44, white))) g.FillPath(fade, track);
            if (v.Progress > 0)
            {
                using (var fill = Round(19, 170, Math.Max(1f,294*(float)v.Progress), 6, 3))
                using (var gradient = new LinearGradientBrush(new Point(19,170), new Point(313,170), Color.FromArgb(255,161,100), gold))
                    g.FillPath(gradient, fill);
            }
            LabelAt(g, "已计薪", 19, 194, 41, 12, lilac);
            LabelAt(g, Plan.Clock(v.Seconds), 62, 194, 80, 13, white, true, false, true);
            decimal pct = v.Progress == 1 ? 100 : Math.Min(99.99m, v.Progress*100);
            LabelAt(g, pct.ToString("F2",culture) + "%", 220, 194, 93, 13, gold, true, true, true);
        }
    }
}
