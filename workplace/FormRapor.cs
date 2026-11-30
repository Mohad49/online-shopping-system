using System;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Windows.Forms;
using OnlineAlisverisSistemi.DAL;

namespace OnlineAlisverisSistemi
{
    public partial class FormRapor : Form
    {
        private DataGridView dgvRapor;
        private Button btnEnCokSatan;
        private Button btnMusteriRaporu;
        private Label lblBaslik;

        public FormRapor()
        {
            InitializeComponent();
            TasarimiOlustur();
        }

        private void TasarimiOlustur()
        {
            this.Text = "Raporlar";
            this.Size = new Size(1100, 620);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.WhiteSmoke;
            this.Font = new Font("Segoe UI", 10);

            Panel pnlUst = new Panel
            {
                Dock = DockStyle.Top,
                Height = 75,
                BackColor = Color.White,
                Padding = new Padding(15, 0, 15, 0)
            };
            this.Controls.Add(pnlUst);

            lblBaslik = new Label
            {
                Text = "Raporlar",
                Font = new Font("Segoe UI", 14, FontStyle.Bold),
                ForeColor = Color.FromArgb(40, 40, 40),
                AutoSize = true,
                Location = new Point(15, 22)
            };
            pnlUst.Controls.Add(lblBaslik);

            btnEnCokSatan = new Button
            {
                Text = "📦  En Çok Satan Ürünler",
                Location = new Point(300, 18),
                Size = new Size(220, 40),
                BackColor = Color.MediumSeaGreen,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 10, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnEnCokSatan.Click += (s, e) => RaporYukle("SATIS");
            pnlUst.Controls.Add(btnEnCokSatan);

            btnMusteriRaporu = new Button
            {
                Text = "👤  Müşteri Raporu",
                Location = new Point(535, 18),
                Size = new Size(200, 40),
                BackColor = Color.DodgerBlue,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 10, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnMusteriRaporu.Click += (s, e) => RaporYukle("MUSTERI");
            pnlUst.Controls.Add(btnMusteriRaporu);

            dgvRapor = new DataGridView
            {
                Dock = DockStyle.Fill,
                BackgroundColor = Color.White,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                ReadOnly = true,
                AllowUserToAddRows = false,
                BorderStyle = BorderStyle.None,
                RowTemplate = { Height = 38 }
            };
            this.Controls.Add(dgvRapor);
            dgvRapor.BringToFront();

         
            RaporYukle("SATIS");
        }

        private void RaporYukle(string tip)
        {
            try
            {
                DataTable dt = new DataTable();

                if (tip == "SATIS")
                {
                    lblBaslik.Text = "En Çok Satan Ürünler";
                    const string sql = @"
                        SELECT TOP 20
                            urun_adi            AS [Ürün Adı],
                            marka               AS [Marka],
                            kategori_adi        AS [Kategori],
                            toplam_satilan_adet AS [Satılan Adet],
                            toplam_ciro         AS [Toplam Ciro (₺)],
                            kac_sipariste_yer_aldi AS [Sipariş Sayısı],
                            kalan_stok          AS [Kalan Stok]
                        FROM vw_en_cok_satan_urunler
                        ORDER BY toplam_satilan_adet DESC;";

                    using (SqlConnection conn = DbConnection.GetOpenConnection())
                    using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                    {
                        cmd.Connection = conn;
                        using (SqlDataReader r = cmd.ExecuteReader())
                            dt.Load(r);
                    }
                }
                else // MUSTERI
                {
                    lblBaslik.Text = "Müşteri Raporu";
                    const string sql = @"
                        EXEC sp_musteri_raporu;";

                    using (SqlConnection conn = DbConnection.GetOpenConnection())
                    using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                    {
                        cmd.Connection = conn;
                        using (SqlDataReader r = cmd.ExecuteReader())
                            dt.Load(r);
                    }

                    // نخفي الأعمدة التقنية
                    if (dt.Columns.Contains("kullanici_id"))
                        dt.Columns.Remove("kullanici_id");
                }

                dgvRapor.DataSource = dt;

               
                dgvRapor.CellFormatting += (s, e) =>
                {
                    if (dgvRapor.Columns[e.ColumnIndex].HeaderText == "musteri_segmenti" ||
                        dgvRapor.Columns[e.ColumnIndex].Name == "musteri_segmenti")
                    {
                        switch (e.Value?.ToString())
                        {
                            case "VIP": e.CellStyle.ForeColor = Color.Purple; e.CellStyle.Font = new Font("Segoe UI", 10, FontStyle.Bold); break;
                            case "Altin": e.CellStyle.ForeColor = Color.Goldenrod; break;
                            case "Gumus": e.CellStyle.ForeColor = Color.Gray; break;
                        }
                    }
                };
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Hata", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }
}