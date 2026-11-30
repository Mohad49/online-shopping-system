using System;
using System.Drawing;
using System.Windows.Forms;
using OnlineAlisverisSistemi.BLL;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi
{
    public partial class FormSiparis : Form
    {
        private readonly SiparisBLL _bll = new SiparisBLL();
        private int _seciliSiparisId = 0;

        private DataGridView dgvSiparisler;
        private ComboBox cmbDurum;
        private Button btnGuncelle;
        private Label lblSecili;

        public FormSiparis()
        {
            InitializeComponent();
            TasarimiOlustur();
            VerileriYukle();
        }

        private void TasarimiOlustur()
        {
            this.Text = "Sipariş Yönetimi";
            this.Size = new Size(1100, 600);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.WhiteSmoke;
            this.Font = new Font("Segoe UI", 10);

            // --- Üst panel: durum güncelleme ---
            Panel pnlUst = new Panel
            {
                Dock = DockStyle.Top,
                Height = 70,
                BackColor = Color.White,
                Padding = new Padding(15, 0, 15, 0)
            };
            this.Controls.Add(pnlUst);

            pnlUst.Controls.Add(new Label
            {
                Text = "Sipariş Yönetimi",
                Font = new Font("Segoe UI", 14, FontStyle.Bold),
                ForeColor = Color.FromArgb(40, 40, 40),
                AutoSize = true,
                Location = new Point(15, 20)
            });

            lblSecili = new Label
            {
                Text = "Seçili sipariş yok",
                ForeColor = Color.Gray,
                AutoSize = true,
                Location = new Point(280, 25)
            };
            pnlUst.Controls.Add(lblSecili);

            cmbDurum = new ComboBox
            {
                Location = new Point(500, 20),
                Width = 180,
                DropDownStyle = ComboBoxStyle.DropDownList
            };
            cmbDurum.Items.AddRange(_bll.GetDurumListesi());
            pnlUst.Controls.Add(cmbDurum);

            btnGuncelle = new Button
            {
                Text = "Durumu Güncelle",
                Location = new Point(695, 18),
                Size = new Size(160, 35),
                BackColor = Color.DodgerBlue,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Font = new Font("Segoe UI", 10, FontStyle.Bold),
                Cursor = Cursors.Hand
            };
            btnGuncelle.Click += BtnGuncelle_Click;
            pnlUst.Controls.Add(btnGuncelle);

            // --- Grid ---
            dgvSiparisler = new DataGridView
            {
                Dock = DockStyle.Fill,
                BackgroundColor = Color.White,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                MultiSelect = false,
                ReadOnly = true,
                AllowUserToAddRows = false,
                BorderStyle = BorderStyle.None,
                RowTemplate = { Height = 38 }
            };
            dgvSiparisler.CellClick += DgvSiparisler_CellClick;
            this.Controls.Add(dgvSiparisler);
            dgvSiparisler.BringToFront();
        }

        private void VerileriYukle()
        {
            try
            {
                var liste = _bll.GetAll();

                
                var dt = new System.Data.DataTable();
                dt.Columns.Add("SiparisId", typeof(int));
                dt.Columns.Add("Müşteri Adı", typeof(string));
                dt.Columns.Add("Tarih", typeof(string));
                dt.Columns.Add("Tutar (₺)", typeof(decimal));
                dt.Columns.Add("Durum", typeof(string));
                dt.Columns.Add("Teslimat Adresi", typeof(string));

                foreach (var s in liste)
                {
                    dt.Rows.Add(
                        s.SiparisId,
                        s.OdemeTipi,   // müşteri adını buraya koymuştuk
                        s.SiparisTarihi.ToString("dd.MM.yyyy HH:mm"),
                        s.ToplamTutar,
                        s.Durum,
                        s.Adres
                    );
                }

                dgvSiparisler.DataSource = dt;
                dgvSiparisler.Columns["SiparisId"].Visible = false;

                // Durum sütununa renk ekle
                dgvSiparisler.RowPrePaint += (s, e) => { }; // placeholder
                dgvSiparisler.CellFormatting += DgvSiparisler_CellFormatting;
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Hata", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void DgvSiparisler_CellClick(object sender, DataGridViewCellEventArgs e)
        {
            if (e.RowIndex < 0) return;
            var row = dgvSiparisler.Rows[e.RowIndex];
            _seciliSiparisId = Convert.ToInt32(row.Cells["SiparisId"].Value);
            string musteri = row.Cells["Müşteri Adı"].Value?.ToString();
            lblSecili.Text = $"Seçili: #{_seciliSiparisId}  —  {musteri}";
            lblSecili.ForeColor = Color.DodgerBlue;
            string mevcutDurum = row.Cells["Durum"].Value?.ToString();
            cmbDurum.SelectedItem = mevcutDurum;
        }

        private void BtnGuncelle_Click(object sender, EventArgs e)
        {
            if (_seciliSiparisId == 0)
            {
                MessageBox.Show("Lütfen güncellenecek siparişi seçin.", "Uyarı",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            if (cmbDurum.SelectedItem == null)
            {
                MessageBox.Show("Lütfen yeni durumu seçin.", "Uyarı",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }
            try
            {
                _bll.DurumGuncelle(_seciliSiparisId, cmbDurum.SelectedItem.ToString());
                MessageBox.Show("Durum başarıyla güncellendi! ✓", "Bilgi",
                    MessageBoxButtons.OK, MessageBoxIcon.Information);
                _seciliSiparisId = 0;
                lblSecili.Text = "Seçili sipariş yok";
                lblSecili.ForeColor = Color.Gray;
                VerileriYukle();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Hata", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void DgvSiparisler_CellFormatting(object sender, DataGridViewCellFormattingEventArgs e)
        {
            if (dgvSiparisler.Columns[e.ColumnIndex].Name != "Durum") return;
            string durum = e.Value?.ToString();
            switch (durum)
            {
                case "Teslim Edildi": e.CellStyle.ForeColor = Color.Green; break;
                case "Iptal Edildi": e.CellStyle.ForeColor = Color.Red; break;
                case "Kargoya Verildi": e.CellStyle.ForeColor = Color.DodgerBlue; break;
                case "Hazirlaniyor": e.CellStyle.ForeColor = Color.Orange; break;
                default: e.CellStyle.ForeColor = Color.Gray; break;
            }
        }
    }
}