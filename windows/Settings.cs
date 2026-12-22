using System;
using System.Drawing;
using System.Windows.Forms;

namespace SecondPay
{
    internal sealed class Settings : Form
    {
        readonly ComboBox unit = new ComboBox(), mode = new ComboBox();
        readonly NumericUpDown amount = new NumericUpDown(), days = new NumericUpDown(), hours = new NumericUpDown();
        readonly DateTimePicker start = new DateTimePicker(), end = new DateTimePicker(),
            lunch = new DateTimePicker(), back = new DateTimePicker();
        readonly CheckBox deduct = new CheckBox();
        readonly Label note = new Label();
        readonly Button ok = new Button();

        public Settings(State s)
        {
            var p = s.Pay;
            Text = "秒薪设置";
            Font = new Font("Microsoft YaHei UI", 10);
            AutoScaleMode = AutoScaleMode.Dpi;
            AutoScaleDimensions = new SizeF(96, 96);
            ClientSize = new Size(394, 460);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterScreen;
            ShowInTaskbar = MaximizeBox = MinimizeBox = false;
            TopMost = s.Pinned;
            BackColor = Color.White;
            unit.Items.AddRange(new object[] { "日薪", "月薪", "年薪", "时薪" });
            unit.DropDownStyle = ComboBoxStyle.DropDownList;
            unit.SelectedIndex = (int)p.UnitType;
            Field("薪资类型", unit, 20);
            amount.Maximum = 99999999;
            amount.DecimalPlaces = 2;
            amount.Value = s.Demo ? 0 : p.Amount;
            Field("薪资金额（元）", amount, 58);
            days.Minimum = 1; days.Maximum = 7; days.Value = p.Days;
            Field("每周天数（从周一算）", days, 96);
            mode.Items.AddRange(new object[] { "按作息计时", "手动计时" });
            mode.DropDownStyle = ComboBoxStyle.DropDownList;
            mode.SelectedIndex = p.Automatic ? 0 : 1;
            Field("计时方式", mode, 134);
            Time(start, p.Start); Time(end, p.End);
            Time(lunch, p.Lunch); Time(back, p.Back);
            Pair("上班 / 下班（北京）", start, end, 178);
            deduct.Text = "扣除午休";
            deduct.Checked = p.Deduct;
            deduct.SetBounds(20, 218, 150, 26);
            Controls.Add(deduct);
            Pair(null, lunch, back, 218);
            hours.Minimum = 0.5m; hours.Maximum = 24;
            hours.DecimalPlaces = 1; hours.Increment = 0.5m; hours.Value = p.ManualHours;
            Field("手动计时工时（小时）", hours, 260);
            note.SetBounds(20, 310, 354, 88);
            Controls.Add(note);
            ok.Text = s.Demo ? "开始计薪" : "保存并重算";
            ok.SetBounds(252, 404, 122, 36);
            ok.DialogResult = DialogResult.OK;
            var cancel = new Button { Text = "取消", DialogResult = DialogResult.Cancel };
            cancel.SetBounds(152, 404, 90, 36);
            Controls.AddRange(new Control[] { ok, cancel });
            AcceptButton = ok; CancelButton = cancel;
            unit.SelectedIndexChanged += RefreshNote;
            mode.SelectedIndexChanged += RefreshNote;
            deduct.CheckedChanged += RefreshNote;
            foreach (var n in new[] { days, hours, amount }) n.ValueChanged += RefreshNote;
            foreach (var t in new[] { start, end, lunch, back }) t.ValueChanged += RefreshNote;
            Shown += delegate { amount.Focus(); amount.Select(0, amount.Text.Length); };
            RefreshNote(null, EventArgs.Empty);
        }

        void Caption(string text, int y)
        {
            var l = new Label { Text = text, TextAlign = ContentAlignment.MiddleLeft };
            l.SetBounds(20, y, 165, 28);
            Controls.Add(l);
        }
        void Field(string text, Control c, int y)
        {
            Caption(text, y);
            c.AccessibleName = text;
            c.SetBounds(190, y, 184, 28);
            Controls.Add(c);
        }
        void Pair(string text, Control a, Control b, int y)
        {
            if (text != null) Caption(text, y);
            a.AccessibleName = text == null ? "午休开始" : "上班时间";
            b.AccessibleName = text == null ? "午休结束" : "下班时间";
            a.SetBounds(190, y, 86, 28); b.SetBounds(288, y, 86, 28);
            Controls.AddRange(new[] { a, b });
        }
        static void Time(DateTimePicker picker, int minutes)
        {
            picker.Format = DateTimePickerFormat.Custom;
            picker.CustomFormat = "HH:mm";
            picker.ShowUpDown = true;
            picker.Value = DateTime.Today.AddMinutes(minutes);
        }
        static int Minute(DateTimePicker picker) { return picker.Value.Hour * 60 + picker.Value.Minute; }
        public Plan Read()
        {
            return new Plan {
                Amount = amount.Value, UnitType = (Unit)unit.SelectedIndex, Days = (int)days.Value,
                Automatic = mode.SelectedIndex == 0, ManualHours = hours.Value,
                Start = Minute(start), End = Minute(end), Deduct = deduct.Checked,
                Lunch = Minute(lunch), Back = Minute(back)
            };
        }
        void RefreshNote(object sender, EventArgs e)
        {
            var p = Read();
            start.Enabled = end.Enabled = deduct.Enabled = p.Automatic;
            lunch.Enabled = back.Enabled = p.Automatic && p.Deduct;
            hours.Enabled = !p.Automatic;
            string error = p.Error();
            ok.Enabled = error == null;
            note.ForeColor = ok.Enabled ? Color.FromArgb(67, 54, 132) : Color.Firebrick;
            note.Text = error ?? String.Format("计薪时长 {0}    时薪 ¥{1:F2}\n{2}",
                Plan.Clock(p.Duration), p.Rate * 3600, p.Automatic ?
                "午休仅扣除工时，下班时间固定为 " + Plan.HM(p.End) + "。" : "从现在开始计薪，右键可暂停或重置。");
        }
    }
}
