using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Management;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

namespace AuraSerial
{
    static class Program
    {
        [STAThread]
        static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }

    sealed class MainForm : Form
    {
        const string Version = "3.0.0";

        static readonly Color ColorBg = Hex("#0d1117");
        static readonly Color ColorHeader = Hex("#161b22");
        static readonly Color ColorField = Hex("#21262d");
        static readonly Color ColorGreen = Hex("#238636");
        static readonly Color ColorGreenHover = Hex("#2ea043");
        static readonly Color ColorBlue = Hex("#1f6feb");
        static readonly Color ColorLink = Hex("#58a6ff");
        static readonly Color ColorText = Hex("#e6edf3");
        static readonly Color ColorMuted = Hex("#8b949e");
        static readonly Color ColorBorder = Hex("#30363d");
        static readonly Color ColorValue = Hex("#79c0ff");

        readonly Font fontTitle = new Font("Segoe UI", 17f, FontStyle.Bold);
        readonly Font fontSection = new Font("Segoe UI", 8f, FontStyle.Bold);
        readonly Font fontLabel = new Font("Segoe UI", 9f);
        readonly Font fontSmall = new Font("Segoe UI", 8f);
        readonly Font fontList = new Font("Consolas", 8f);
        readonly Font fontButton = new Font("Segoe UI", 11f, FontStyle.Bold);

        readonly Dictionary<string, TextBox> fields = new Dictionary<string, TextBox>();
        readonly ListBox programList = new ListBox();
        readonly Label programStatus = new Label();
        readonly Button saveButton = new Button();

        List<string> loadedPrograms = new List<string>();
        int y;
        bool dataReady;

        public MainForm()
        {
            Text = "Aura Serial  v" + Version;
            BackColor = ColorBg;
            FormBorderStyle = FormBorderStyle.FixedSingle;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            Font = fontLabel;
            DoubleBuffered = true;

            try
            {
                Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch (Exception)
            {
            }

            BuildLayout();
            Shown += OnShown;
            FormClosed += OnFormClosed;
        }

        void BuildLayout()
        {
            var bar = new Panel();
            bar.BackColor = ColorBlue;
            bar.Location = new Point(0, 0);
            bar.Size = new Size(560, 4);
            Controls.Add(bar);
            y = 4;

            var header = new Panel();
            header.BackColor = ColorHeader;
            header.Location = new Point(0, y);
            header.Size = new Size(560, 72);

            var logo = LoadLogo();
            if (logo != null)
            {
                var picture = new PictureBox();
                picture.Image = logo;
                picture.SizeMode = PictureBoxSizeMode.Zoom;
                picture.BackColor = ColorHeader;
                picture.Location = new Point(16, 8);
                picture.Size = new Size(48, 56);
                header.Controls.Add(picture);
            }

            var title = new Label();
            title.Text = "AURA SERIAL";
            title.Font = fontTitle;
            title.ForeColor = ColorText;
            title.BackColor = ColorHeader;
            title.TextAlign = ContentAlignment.MiddleCenter;
            title.Location = new Point(0, 10);
            title.Size = new Size(560, 30);

            var subtitle = new Label();
            subtitle.Text = "Sistema de Registro de Equipos";
            subtitle.Font = fontSmall;
            subtitle.ForeColor = ColorMuted;
            subtitle.BackColor = ColorHeader;
            subtitle.TextAlign = ContentAlignment.MiddleCenter;
            subtitle.Location = new Point(0, 42);
            subtitle.Size = new Size(560, 20);

            header.Controls.Add(title);
            header.Controls.Add(subtitle);
            Controls.Add(header);
            y += 74;

            AddSeparator(y);
            y += 8;

            AddSection("DATOS DEL TECNICO");
            AddField("Nombre", "Nombre", true);
            AddField("Obra", "Obra", true);
            y += 6;

            AddSection("INFORMACION DEL EQUIPO");
            AddField("Marca", "Marca", false);
            AddField("Modelo", "Modelo", false);
            AddField("Serial", "N Serie", false);
            AddField("User", "Usuario", false);
            AddField("Computer", "Nombre equipo", false);
            y += 6;

            AddSection("PROGRAMAS INSTALADOS");

            programList.Font = fontList;
            programList.BackColor = ColorField;
            programList.ForeColor = ColorValue;
            programList.BorderStyle = BorderStyle.FixedSingle;
            programList.SelectionMode = SelectionMode.One;
            programList.Location = new Point(28, y);
            programList.Size = new Size(504, 148);
            programList.TabStop = false;
            programList.HorizontalScrollbar = true;
            Controls.Add(programList);
            y += 156;

            programStatus.Text = "Cargando lista de programas...";
            programStatus.Font = fontSmall;
            programStatus.ForeColor = ColorMuted;
            programStatus.BackColor = ColorBg;
            programStatus.Location = new Point(28, y);
            programStatus.Size = new Size(504, 18);
            Controls.Add(programStatus);
            y += 22;

            AddSeparator(y + 6);

            var footer = new Panel();
            footer.BackColor = ColorHeader;
            footer.Location = new Point(0, y + 8);
            footer.Size = new Size(560, 66);

            saveButton.Text = "CARGANDO DATOS...";
            saveButton.Font = fontButton;
            saveButton.BackColor = Hex("#1a4d28");
            saveButton.ForeColor = ColorText;
            saveButton.FlatStyle = FlatStyle.Flat;
            saveButton.FlatAppearance.BorderSize = 0;
            saveButton.Size = new Size(240, 40);
            saveButton.Location = new Point(160, 12);
            saveButton.Enabled = false;
            saveButton.Cursor = Cursors.Hand;
            saveButton.MouseEnter += delegate
            {
                if (saveButton.Enabled) saveButton.BackColor = ColorGreenHover;
            };
            saveButton.MouseLeave += delegate
            {
                if (saveButton.Enabled) saveButton.BackColor = ColorGreen;
            };
            saveButton.Click += OnSave;
            footer.Controls.Add(saveButton);

            var versionLabel = new Label();
            versionLabel.Text = "Version " + Version;
            versionLabel.Font = fontSmall;
            versionLabel.ForeColor = ColorMuted;
            versionLabel.BackColor = ColorHeader;
            versionLabel.TextAlign = ContentAlignment.MiddleCenter;
            versionLabel.Location = new Point(0, 52);
            versionLabel.Size = new Size(560, 14);
            footer.Controls.Add(versionLabel);

            Controls.Add(footer);
            ClientSize = new Size(560, y + 74);
            AcceptButton = saveButton;

            fields["User"].Text = Environment.MachineName + "\\" + Environment.UserName;
            fields["Computer"].Text = Environment.MachineName;
        }

        void AddSeparator(int top)
        {
            var line = new Panel();
            line.BackColor = ColorBorder;
            line.Location = new Point(0, top);
            line.Size = new Size(560, 1);
            Controls.Add(line);
        }

        void AddSection(string text)
        {
            var label = new Label();
            label.Text = text;
            label.Font = fontSection;
            label.ForeColor = ColorLink;
            label.BackColor = ColorBg;
            label.AutoSize = true;
            label.Location = new Point(28, y + 8);
            Controls.Add(label);

            int lineX = 28 + label.PreferredWidth + 10;
            var line = new Panel();
            line.BackColor = ColorBorder;
            line.Location = new Point(lineX, y + 17);
            line.Size = new Size(Math.Max(0, 560 - lineX - 28), 1);
            Controls.Add(line);
            y += 34;
        }

        void AddField(string key, string caption, bool editable)
        {
            var label = new Label();
            label.Text = caption;
            label.Font = fontLabel;
            label.ForeColor = ColorMuted;
            label.BackColor = ColorBg;
            label.Location = new Point(28, y + 3);
            label.Size = new Size(110, 22);

            var box = new TextBox();
            box.Font = fontLabel;
            box.BorderStyle = BorderStyle.FixedSingle;
            box.Location = new Point(142, y);
            box.Size = new Size(390, 26);
            box.ReadOnly = !editable;
            box.BackColor = editable ? ColorField : ColorBg;
            box.ForeColor = editable ? ColorText : ColorValue;
            box.TabStop = editable;
            if (!editable) box.Text = "Cargando...";

            Controls.Add(label);
            Controls.Add(box);
            fields[key] = box;
            y += 32;
        }

        void OnShown(object sender, EventArgs e)
        {
            fields["Nombre"].Focus();
            Task.Factory.StartNew(LoadMachineData);
        }

        void LoadMachineData()
        {
            string brand = QueryWmi("Win32_ComputerSystem", "Manufacturer");
            string model = QueryWmi("Win32_ComputerSystem", "Model");
            string serial = QueryWmi("Win32_BIOS", "SerialNumber");
            List<string> found = GetInstalledPrograms();

            if (IsDisposed) return;
            BeginInvoke(new Action(delegate
            {
                if (IsDisposed) return;
                fields["Marca"].Text = brand;
                fields["Modelo"].Text = model;
                fields["Serial"].Text = serial;
                loadedPrograms = found;
                programList.BeginUpdate();
                programList.Items.Clear();
                for (int i = 0; i < found.Count; i++)
                    programList.Items.Add("  " + found[i]);
                programList.EndUpdate();
                programStatus.Text = "  " + found.Count + " programas instalados detectados.";
                programStatus.ForeColor = ColorGreenHover;
                dataReady = true;
                saveButton.Enabled = true;
                saveButton.BackColor = ColorGreen;
                saveButton.Text = "GUARDAR REGISTRO";
            }));
        }

        void OnSave(object sender, EventArgs e)
        {
            if (!dataReady) return;

            string nombre = fields["Nombre"].Text.Trim();
            string obra = fields["Obra"].Text.Trim();
            if (nombre.Length == 0)
            {
                MessageBox.Show(this, "Por favor ingresa el Nombre del tecnico.", "Campo requerido", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                fields["Nombre"].Focus();
                return;
            }
            if (obra.Length == 0)
            {
                MessageBox.Show(this, "Por favor ingresa el nombre de la Obra.", "Campo requerido", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                fields["Obra"].Focus();
                return;
            }

            saveButton.Enabled = false;
            saveButton.Text = "GUARDANDO...";

            try
            {
                string registros = Path.Combine(AppDirectory(), "registros");
                Directory.CreateDirectory(registros);

                DateTime now = DateTime.Now;
                string safeName = Regex.Replace(nombre, "[\\\\/:*?\"<>|]", "_");
                string fileName = safeName + "_" + now.ToString("yyyyMMdd_HHmmss") + ".txt";
                string path = Path.Combine(registros, fileName);

                var lines = new List<string>();
                string sep = new string('=', 62);
                string sep2 = new string('-', 62);
                lines.Add(sep);
                lines.Add("        AURA SERIAL  -  REGISTRO DE EQUIPO");
                lines.Add("        Version " + Version);
                lines.Add(sep);
                lines.Add("");
                lines.Add("  Fecha y hora  : " + now.ToString("dd/MM/yyyy  HH:mm:ss"));
                lines.Add("  Nombre        : " + nombre);
                lines.Add("  Obra          : " + obra);
                lines.Add("");
                lines.Add(sep2);
                lines.Add("  INFORMACION DEL EQUIPO");
                lines.Add(sep2);
                lines.Add("  Marca         : " + fields["Marca"].Text);
                lines.Add("  Modelo        : " + fields["Modelo"].Text);
                lines.Add("  N Serie       : " + fields["Serial"].Text);
                lines.Add("  Usuario       : " + fields["User"].Text);
                lines.Add("  Nombre equipo : " + fields["Computer"].Text);
                lines.Add("");
                lines.Add(sep2);
                lines.Add("  PROGRAMAS INSTALADOS  (" + loadedPrograms.Count + " encontrados)");
                lines.Add(sep2);
                for (int i = 0; i < loadedPrograms.Count; i++)
                    lines.Add(string.Format("  {0,4}.  {1}", i + 1, loadedPrograms[i]));
                lines.Add("");
                lines.Add(sep);
                lines.Add("  Fin del registro");
                lines.Add(sep);

                File.WriteAllLines(path, lines.ToArray(), new UTF8Encoding(true));

                MessageBox.Show(this, "Registro guardado correctamente.\n\nArchivo: " + fileName, "Guardado", MessageBoxButtons.OK, MessageBoxIcon.Information);
                Process.Start("explorer.exe", "/select,\"" + path + "\"");
                Close();
            }
            catch (Exception ex)
            {
                saveButton.Enabled = true;
                saveButton.BackColor = ColorGreen;
                saveButton.Text = "GUARDAR REGISTRO";
                MessageBox.Show(this, "No se pudo guardar el registro.\n\n" + ex.Message, "Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        static string AppDirectory()
        {
            return Path.GetDirectoryName(Application.ExecutablePath);
        }

        static string QueryWmi(string className, string property)
        {
            try
            {
                using (var searcher = new ManagementObjectSearcher("SELECT " + property + " FROM " + className))
                using (var results = searcher.Get())
                {
                    foreach (ManagementObject item in results)
                    {
                        using (item)
                        {
                            object value = item[property];
                            if (value == null) continue;
                            string text = value.ToString().Trim();
                            if (text.Length > 0) return text;
                        }
                    }
                }
            }
            catch (Exception)
            {
            }
            return "No disponible";
        }

        static List<string> GetInstalledPrograms()
        {
            var names = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            ReadUninstall(RegistryHive.LocalMachine, RegistryView.Registry64, names);
            ReadUninstall(RegistryHive.LocalMachine, RegistryView.Registry32, names);
            ReadUninstall(RegistryHive.CurrentUser, RegistryView.Default, names);

            var skip = new Regex(@"^(KB\d|Hotfix|Security Update|Update for |Windows Driver Package)", RegexOptions.IgnoreCase);
            var list = new List<string>();
            foreach (string name in names)
            {
                if (!skip.IsMatch(name)) list.Add(name);
            }
            list.Sort(StringComparer.CurrentCultureIgnoreCase);
            return list;
        }

        static void ReadUninstall(RegistryHive hive, RegistryView view, ISet<string> names)
        {
            try
            {
                using (RegistryKey baseKey = RegistryKey.OpenBaseKey(hive, view))
                using (RegistryKey key = baseKey.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"))
                {
                    if (key == null) return;
                    foreach (string subName in key.GetSubKeyNames())
                    {
                        try
                        {
                            using (RegistryKey sub = key.OpenSubKey(subName))
                            {
                                if (sub == null) continue;
                                object display = sub.GetValue("DisplayName");
                                if (display == null) continue;
                                string text = display.ToString().Trim();
                                if (text.Length > 0) names.Add(text);
                            }
                        }
                        catch (Exception)
                        {
                        }
                    }
                }
            }
            catch (Exception)
            {
            }
        }

        static Bitmap LoadLogo()
        {
            Stream stream = typeof(MainForm).Assembly.GetManifestResourceStream("Aura.Logo");
            if (stream == null) return null;
            using (stream)
            using (Image image = Image.FromStream(stream))
            using (var source = new Bitmap(image))
            {
                var bmp = new Bitmap(source.Width, source.Height, PixelFormat.Format32bppArgb);
                var rect = new Rectangle(0, 0, source.Width, source.Height);
                using (Graphics graphics = Graphics.FromImage(bmp))
                    graphics.DrawImage(source, rect);

                BitmapData data = bmp.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
                try
                {
                    int count = Math.Abs(data.Stride) * bmp.Height;
                    byte[] buffer = new byte[count];
                    Marshal.Copy(data.Scan0, buffer, 0, count);
                    for (int i = 0; i < buffer.Length; i += 4)
                    {
                        if (buffer[i + 2] >= 242 && buffer[i + 1] >= 242 && buffer[i] >= 242)
                            buffer[i + 3] = 0;
                    }
                    Marshal.Copy(buffer, 0, data.Scan0, count);
                }
                finally
                {
                    bmp.UnlockBits(data);
                }
                return bmp;
            }
        }

        static Color Hex(string html)
        {
            return ColorTranslator.FromHtml(html);
        }

        void OnFormClosed(object sender, FormClosedEventArgs e)
        {
            fontTitle.Dispose();
            fontSection.Dispose();
            fontLabel.Dispose();
            fontSmall.Dispose();
            fontList.Dispose();
            fontButton.Dispose();
        }
    }
}
