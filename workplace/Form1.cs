using System;
using System.Drawing;
using System.Windows.Forms;

namespace OnlineAlisverisSistemi
{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
            TasarimiOlustur();
        }

        private void TasarimiOlustur()
        {
            this.Text = "Online Alışveriş Sistemi";
            this.Size = new Size(500, 400);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.WhiteSmoke;
            this.Font = new Font("Segoe UI", 11);
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;

            // Başlık
            var lblBaslik = new Label
            {
                Text = "🛒 Online Alışveriş Sistemi",
                Font = new Font("Segoe UI", 16, FontStyle.Bold),
                ForeColor = Color.FromArgb(40, 40, 40),
                AutoSize = true,
                Location = new Point(70, 30)
            };
            this.Controls.Add(lblBaslik);

            var lblAlt = new Label
            {
                Text = "Yönetim Paneli",
                Font = new Font("Segoe UI", 10),
                ForeColor = Color.Gray,
                AutoSize = true,
                Location = new Point(185, 70)
            };
            this.Controls.Add(lblAlt);

            // Butonlar
            this.Controls.Add(MenuButon("📦  Ürün Yönetimi", Color.MediumSeaGreen, new Point(100, 120), (s, e) => new FormUrun().Show()));
            this.Controls.Add(MenuButon("🧾  Sipariş Yönetimi", Color.DodgerBlue, new Point(100, 185), (s, e) => new FormSiparis().Show()));
            this.Controls.Add(MenuButon("📊  Raporlar", Color.MediumPurple, new Point(100, 250), (s, e) => new FormRapor().Show()));
        }

        private Button MenuButon(string text, Color renk, Point konum, EventHandler tikla)
        {
            var btn = new Button
            {
                Text = text,
                Location = konum,
                Size = new Size(280, 50),
                BackColor = renk,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 12, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btn.FlatAppearance.BorderSize = 0;
            btn.Click += tikla;
            return btn;
        }
    }
}