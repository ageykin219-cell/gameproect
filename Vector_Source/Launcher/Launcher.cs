using System;
using System.IO;
using System.Diagnostics;
using System.Windows.Forms;
class StartGame
{
    [STAThread]
    static void Main(string[] args)
    {
        string root = AppDomain.CurrentDomain.BaseDirectory;
        string game = Path.Combine(root, "Project");
        string editor = Path.Combine(root, "Engine", "Godot_v4.8-stable_mono_win64.exe");
        if (!File.Exists(editor) || !File.Exists(Path.Combine(game,"project.godot")))
        {
            MessageBox.Show("Распакуйте весь архив и сохраните папки Engine и Project рядом с Vector3D.exe.");
            return;
        }
        try
        {
            var start = new ProcessStartInfo(editor);
            start.WorkingDirectory = game;
            start.UseShellExecute = false;
            start.Arguments = "--path \"" + game + "\"";
            if (args.Length == 1 && args[0] == "--verify")
                start.Arguments += " --headless --script res://Check.gd --quit-after 1500 --log-file \""+
                                   Path.Combine(root, "Verification.log")+"\"";
            using (var p = Process.Start(start))
            {
                p.WaitForExit();
                Environment.ExitCode = p.ExitCode;
            }
        }
        catch(Exception ex) { MessageBox.Show(ex.Message); Environment.ExitCode = 1; }
    }
}
