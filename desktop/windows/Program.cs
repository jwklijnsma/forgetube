namespace Forgetube;

public static class Program
{
    [STAThread]
    public static void Main(string[] args)
    {
        if (args.Length == 3 && args[0] == Updater.FinishArgument && int.TryParse(args[2], out var oldProcess))
        {
            try
            {
                Updater.Finish(Environment.ProcessPath!, args[1], oldProcess);
            }
            catch (Exception e)
            {
                System.Windows.MessageBox.Show($"{e.Message}\n\nDownload it from {Updater.ReleasePage}", "Update failed");
            }
            return;
        }
        Updater.CleanUp();

        var app = new System.Windows.Application
        {
            ShutdownMode = System.Windows.ShutdownMode.OnMainWindowClose
        };
        app.Run(new MainWindow());
    }
}