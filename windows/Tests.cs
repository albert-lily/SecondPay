using System;
using System.Drawing;
using System.IO;
using System.Windows.Forms;

namespace SecondPay
{
    internal static class Tests
    {
        static void Check(bool ok, string name)
        {
            if (!ok) throw new InvalidOperationException(name);
            Console.WriteLine("PASS " + name);
        }

        public static void Run()
        {
            // Monday, 09:00 in Beijing. The host time zone is irrelevant.
            var nine = new DateTime(2026, 1, 5, 1, 0, 0, DateTimeKind.Utc);
            var s = new State();
            var p = new Plan { Amount = 720, Lunch = 720, Back = 810, Days = 5 };
            s.Begin(p, nine);
            Check(s.At(nine.AddSeconds(-1)).Earned == 0, "before work");
            Check(s.At(nine.AddHours(3)).Status == "午休中", "break begins");
            Check(s.At(nine.AddHours(4.5)).Seconds == 10800, "break excluded");
            var half = s.At(nine.AddHours(5.25));
            Check(half.Earned == 360 && half.Progress == 0.5m, "half-day pay");
            Check(s.At(nine.AddHours(9)).Earned == 720 && s.At(nine.AddHours(12)).Progress == 1, "18:00 cap");
            p.Deduct = false;
            Check(p.Duration == 32400 && p.End == 1080 && s.At(nine.AddHours(9)).Earned == 720, "unchanged end");
            Check(s.At(nine.AddDays(1)).Seconds == 0 && s.At(nine.AddDays(5)).Status == "休息日", "new day and weekend");
            p.Start = p.End;
            Check(p.Error() != null, "reject invalid shift");
            p = new Plan { Automatic = false, Days = 5 };
            decimal[] amounts = { 800, 17320, 208000, 100 };
            for (int i = 0; i < amounts.Length; ++i)
            {
                p.UnitType = (Unit)i; p.Amount = amounts[i];
                Check(Math.Abs(p.Total - 800) < 0.0001m, p.UnitType.ToString());
            }
            s.Begin(p, nine);
            s.Toggle(nine.AddHours(1));
            Check(s.At(nine.AddHours(2)).Seconds == 3600, "manual pause");
            s.Toggle(nine.AddHours(3));
            Check(s.At(nine.AddHours(4)).Seconds == 7200, "manual resume");
            var path = Path.Combine(Path.GetTempPath(), Guid.NewGuid().ToString(), "settings.xml");
            s.Save(path);
            s.Save(path);
            Check(State.Load(path).At(nine.AddHours(4)).Seconds == 7200, "settings roundtrip");
            s = new State();
            using (var w = new Widget(s, path))
            {
                w.Preview = nine.AddHours(6).AddMinutes(12).AddSeconds(36);
                w.Show(); Application.DoEvents();
                Check(w.Visible && w.Width >= 332, "native widget window");
                Capture(w, "build/widget.png");
                using (var editor = new Settings(s))
                {
                    editor.Show(w); Application.DoEvents();
                    var copy = editor.Read();
                    Check(editor.Visible && copy.End == 1080 && copy.Start == 540 && copy.Deduct, "settings window");
                    foreach (Control c in editor.Controls) if (c is CheckBox) ((CheckBox)c).Checked = false;
                    Check(editor.Read().Duration == 32400 && editor.Read().End == 1080, "lunch checkbox");
                    Capture(editor, "build/settings.png");
                    editor.Close();
                }
                w.Close();
            }
            Check(State.Load(path).Positioned, "saved position");
        }

        static void Capture(Form form, string path)
        {
            using (var image = new Bitmap(form.Width, form.Height))
            {
                form.DrawToBitmap(image, new Rectangle(Point.Empty, form.Size));
                image.Save(path, System.Drawing.Imaging.ImageFormat.Png);
            }
        }
    }
}
