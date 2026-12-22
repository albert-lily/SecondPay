using System;
using System.IO;
using System.Xml;
using System.Xml.Serialization;

namespace SecondPay
{
    public enum Unit { Daily, Monthly, Yearly, Hourly }

    // Times of day are stored as minutes from midnight in Beijing.
    public sealed class Plan
    {
        public Unit UnitType = Unit.Daily;
        public decimal Amount = 800m, ManualHours = 8m;
        public int Days = 7, Start = 540, End = 1080, Lunch = 720, Back = 780;
        public bool Automatic = true, Deduct = true;

        public Plan Copy() { return (Plan)MemberwiseClone(); }

        public string Error()
        {
            if (Amount < 0.01m || Amount > 99999999m) return "请输入 0.01 至 99,999,999 元的金额。";
            if (Days < 1 || Days > 7 || !Enum.IsDefined(typeof(Unit), UnitType)) return "请检查工作日和薪资类型。";
            if (ManualHours < 0.5m || ManualHours > 24m) return "每日工时应在 0.5 至 24 小时之间。";
            if (Automatic && (Start < 0 || End >= 1440 || End <= Start)) return "下班时间须晚于上班时间，且在同一天。";
            if (Automatic && Deduct && (Lunch <= Start || Back <= Lunch || Back >= End))
                return "请将午休的起止时间设在上下班之间。";
            return null;
        }

        public int Duration
        {
            get { return Automatic ? (End - Start - (Deduct ? Back - Lunch : 0)) * 60 : (int)(ManualHours * 3600); }
        }

        public decimal Total
        {
            get
            {
                switch (UnitType)
                {
                    case Unit.Yearly: return Amount / (Days * 52m);
                    case Unit.Monthly: return Amount / (Days * 4.33m);
                    case Unit.Hourly: return Amount * Duration / 3600m;
                    default: return Amount;
                }
            }
        }

        public decimal Rate { get { return Total / Duration; } }
        public static DateTime Beijing(DateTime utc) { return utc.AddHours(8); }
        public static string Clock(int sec)
        {
            return String.Format("{0:00}:{1:00}:{2:00}", sec / 3600, sec / 60 % 60, sec % 60);
        }
        public static string HM(int minute) { return String.Format("{0:00}:{1:00}", minute / 60, minute % 60); }
    }

    public sealed class State
    {
        public Plan Pay = new Plan();
        public bool Demo = true, Hidden, Pinned, Paused, Positioned;
        public int X, Y, RateIndex;
        public DateTime Origin = DateTime.UtcNow, Anchor = DateTime.UtcNow;
        public double Credit;
        public void Begin(Plan plan, DateTime utc)
        {
            Pay = plan;
            Origin = Anchor = utc;
            Demo = Paused = false;
            Credit = 0;
        }

        public Snapshot At(DateTime utc)
        {
            var now = Plan.Beijing(utc);
            if (!Pay.Automatic)
            {
                double seconds = Credit + (Paused ? 0 : Math.Max(0, (utc - Anchor).TotalSeconds));
                return new Snapshot(Pay, now, seconds, seconds >= Pay.Duration ? "已完成" : Paused ? "已暂停" : "计薪中");
            }
            if (((int)now.DayOfWeek + 6) % 7 >= Pay.Days) return new Snapshot(Pay, now, 0, "休息日");
            int t = (int)now.TimeOfDay.TotalSeconds;
            if (t < Pay.Start * 60) return new Snapshot(Pay, now, 0, "未上班");
            if (t >= Pay.End * 60) return new Snapshot(Pay, now, Pay.Duration, "已下班");
            int paid = t - Pay.Start * 60;
            if (Pay.Deduct && t >= Pay.Lunch * 60)
            {
                paid -= Math.Min(t, Pay.Back * 60) - Pay.Lunch * 60;
                if (t < Pay.Back * 60) return new Snapshot(Pay, now, paid, "午休中");
            }
            return new Snapshot(Pay, now, paid, "计薪中");
        }

        public void Toggle(DateTime utc)
        {
            if (Pay.Automatic) return;
            if (!Paused) Credit = Math.Min(Pay.Duration, Credit + Math.Max(0, (utc - Anchor).TotalSeconds));
            Anchor = utc;
            Paused = !Paused;
        }

        public void Save(string file)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(file));
            string temp = file + ".tmp";
            using (var stream = File.Create(temp)) new XmlSerializer(typeof(State)).Serialize(stream, this);
            if (File.Exists(file)) File.Replace(temp, file, null);
            else File.Move(temp, file);
        }

        public static State Load(string file)
        {
            if (!File.Exists(file)) return new State();
            var settings = new XmlReaderSettings { DtdProcessing = DtdProcessing.Prohibit, MaxCharactersInDocument = 65536 };
            using (var reader = XmlReader.Create(file, settings))
            {
                var s = (State)new XmlSerializer(typeof(State)).Deserialize(reader);
                if (s.Pay == null || s.Pay.Error() != null || s.RateIndex < 0 || s.RateIndex > 2)
                    throw new InvalidDataException("设置无效");
                return s;
            }
        }
    }

    public sealed class Snapshot
    {
        public readonly DateTime Now;
        public readonly int Seconds;
        public readonly decimal Progress, Earned;
        public readonly string Status;
        public Snapshot(Plan p, DateTime now, double seconds, string status)
        {
            Now = now;
            Status = status;
            Seconds = (int)Math.Min(p.Duration, Math.Max(0, seconds));
            Progress = (decimal)Seconds / p.Duration;
            Earned = p.Total * Progress;
        }
    }
}
