using System;
using System.Drawing;
using System.IO;
using System.Threading;
using System.Windows.Forms;

namespace SecondPay
{
    static class Program
    {
        [STAThread]
        static int Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
#if TEST
            try { Tests.Run(); return 0; }
            catch (Exception e) { Console.Error.WriteLine(e); return 1; }
#else
            bool owner;
            using (var guard = new Mutex(true, @"Local\SecondPay.Widget", out owner))
            {
                if (!owner)
                {
                    MessageBox.Show("秒薪已运行，请双击系统托盘中的金币图标。", "秒薪");
                    return 0;
                }
                string folder = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                string file = Path.Combine(folder, "SecondPay", "settings.xml");
                try
                {
                    var state = State.Load(file);
                    Application.Run(new Widget(state, file));
                    return 0;
                }
                catch (Exception ex)
                {
                    MessageBox.Show("无法运行秒薪。\n" + ex.Message + "\n设置文件位置：" + file, "秒薪");
                    return 1;
                }
            }
#endif
        }
    }
}
