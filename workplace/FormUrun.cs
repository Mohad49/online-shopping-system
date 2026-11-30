using System;
using System.Drawing;
using System.Windows.Forms;
using OnlineAlisverisSistemi.BLL;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi
{
    public partial class FormUrun : Form
    {
        private readonly UrunBLL _urunBll = new UrunBLL();
        private int _seciliUrunId = 0;

     
        private DataGridView dgvUrunler;
        private TextBox txtAd, txtFiyat, txtStok;
        private ComboBox cmbKategori;
        private Button btnEkle, btnGuncelle, btnSil, btnTemizle;

        public FormUrun()
        {
            InitializeComponent();
            TasarimiOlustur();
            VerileriYukle();   
        }

      
        private void TasarimiOlustur()
        {
            this.Text = "Ürün Yönetimi ";
            this.Size = new Size(1000, 600);
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = Color.WhiteSmoke;
            this.Font = new Font("Segoe UI", 10);

            
            Panel pnlSol = new Panel { Dock = DockStyle.Left, Width = 320, BackColor = Color.White, Padding = new Padding(20) };
            this.Controls.Add(pnlSol);

            
            Label lblBaslik = new Label { Text = "Ürün Bilgileri", Font = new Font("Segoe UI", 16, FontStyle.Bold), ForeColor = Color.FromArgb(40, 40, 40), AutoSize = true, Location = new Point(20, 20) };
            pnlSol.Controls.Add(lblBaslik);

            
            pnlSol.Controls.Add(new Label { Text = "Ürün Adı:", Location = new Point(20, 80), AutoSize = true });
            txtAd = new TextBox { Location = new Point(20, 105), Width = 260, Font = new Font("Segoe UI", 11) };
            pnlSol.Controls.Add(txtAd);

          
            pnlSol.Controls.Add(new Label { Text = "Fiyat (₺):", Location = new Point(20, 150), AutoSize = true });
            txtFiyat = new TextBox { Location = new Point(20, 175), Width = 260, Font = new Font("Segoe UI", 11) };
            pnlSol.Controls.Add(txtFiyat);

           
            pnlSol.Controls.Add(new Label { Text = "Stok Miktarı:", Location = new Point(20, 220), AutoSize = true });
            txtStok = new TextBox { Location = new Point(20, 245), Width = 260, Font = new Font("Segoe UI", 11) };
            pnlSol.Controls.Add(txtStok);

            
            pnlSol.Controls.Add(new Label { Text = "Kategori:", Location = new Point(20, 290), AutoSize = true });
            cmbKategori = new ComboBox { Location = new Point(20, 315), Width = 260, Font = new Font("Segoe UI", 11), DropDownStyle = ComboBoxStyle.DropDownList };
            pnlSol.Controls.Add(cmbKategori);

         
            btnEkle = CreateButton("Ekle", Color.MediumSeaGreen, new Point(20, 380));
            btnEkle.Click += BtnEkle_Click;
            pnlSol.Controls.Add(btnEkle);

            btnGuncelle = CreateButton("Güncelle", Color.DodgerBlue, new Point(155, 380));
            btnGuncelle.Click += BtnGuncelle_Click;
            pnlSol.Controls.Add(btnGuncelle);

            btnSil = CreateButton("Sil", Color.Crimson, new Point(20, 435));
            btnSil.Click += BtnSil_Click;
            pnlSol.Controls.Add(btnSil);

            btnTemizle = CreateButton("Temizle", Color.Gray, new Point(155, 435));
            btnTemizle.Click += (s, e) => FormuTemizle();
            pnlSol.Controls.Add(btnTemizle);

            
            dgvUrunler = new DataGridView
            {
                Dock = DockStyle.Fill,
                BackgroundColor = Color.White,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                MultiSelect = false,
                ReadOnly = true,
                AllowUserToAddRows = false,
                BorderStyle = BorderStyle.None,
                RowTemplate = { Height = 40 }
            };
            dgvUrunler.CellClick += DgvUrunler_CellClick;
            this.Controls.Add(dgvUrunler);
            dgvUrunler.BringToFront(); 
        }

        
        private Button CreateButton(string text, Color bg, Point loc)
        {
            return new Button
            {
                Text = text,
                BackColor = bg,
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Location = loc,
                Size = new Size(125, 45),
                Cursor = Cursors.Hand,
                Font = new Font("Segoe UI", 10, FontStyle.Bold)
            };
        }

        
        private void VerileriYukle()
        {
            try
            {
                
                cmbKategori.DataSource = _urunBll.GetAllKategoriler();
                cmbKategori.DisplayMember = "Ad";
                cmbKategori.ValueMember = "KategoriId";
                cmbKategori.SelectedIndex = -1;


                dgvUrunler.DataSource = _urunBll.GetAllProducts();

                
                if (dgvUrunler.Columns["UrunId"] != null)
                {
                    dgvUrunler.Columns["UrunId"].Visible = false;
                    dgvUrunler.Columns["KategoriId"].Visible = false;
                    dgvUrunler.Columns["Aciklama"].Visible = false;
                    dgvUrunler.Columns["ResimYolu"].Visible = false;
                    dgvUrunler.Columns["Aktif"].Visible = false;
                    dgvUrunler.Columns["OlusturmaTarihi"].Visible = false;
                }
            }
            catch (Exception ex) { MessageBox.Show(ex.Message, "Hata", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        
        private void DgvUrunler_CellClick(object sender, DataGridViewCellEventArgs e)
        {
            if (e.RowIndex >= 0)
            {
                DataGridViewRow row = dgvUrunler.Rows[e.RowIndex];
                _seciliUrunId = Convert.ToInt32(row.Cells["UrunId"].Value);
                txtAd.Text = row.Cells["Ad"].Value?.ToString();
                txtFiyat.Text = row.Cells["Fiyat"].Value?.ToString();
                txtStok.Text = row.Cells["StokMiktari"].Value?.ToString();
                cmbKategori.SelectedValue = row.Cells["KategoriId"].Value;
            }
        }

        
        private void BtnEkle_Click(object sender, EventArgs e)
        {
            try
            {
                Urun u = new Urun
                {
                    Ad = txtAd.Text,
                    Fiyat = string.IsNullOrWhiteSpace(txtFiyat.Text) ? 0 : Convert.ToDecimal(txtFiyat.Text),
                    StokMiktari = string.IsNullOrWhiteSpace(txtStok.Text) ? 0 : Convert.ToInt32(txtStok.Text),
                    KategoriId = cmbKategori.SelectedValue != null ? Convert.ToInt32(cmbKategori.SelectedValue) : 0,
                    Aktif = true
                };
                _urunBll.AddProduct(u);
                VerileriYukle();
                FormuTemizle();
                MessageBox.Show("Ürün başarıyla eklendi! ", "Bilgi", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex) { MessageBox.Show(ex.Message, "Uyarı", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        }

        
        private void BtnGuncelle_Click(object sender, EventArgs e)
        {
            if (_seciliUrunId == 0) { MessageBox.Show("Lütfen güncellenecek ürünü seçin."); return; }
            try
            {
                Urun u = new Urun
                {
                    UrunId = _seciliUrunId,
                    Ad = txtAd.Text,
                    Fiyat = string.IsNullOrWhiteSpace(txtFiyat.Text) ? 0 : Convert.ToDecimal(txtFiyat.Text),
                    StokMiktari = string.IsNullOrWhiteSpace(txtStok.Text) ? 0 : Convert.ToInt32(txtStok.Text),
                    KategoriId = cmbKategori.SelectedValue != null ? Convert.ToInt32(cmbKategori.SelectedValue) : 0,
                    Aktif = true
                };
                _urunBll.UpdateProduct(u);
                VerileriYukle();
                FormuTemizle();
                MessageBox.Show("Ürün başarıyla güncellendi! ", "Bilgi", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex) { MessageBox.Show(ex.Message, "Uyarı", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        }

        
        private void BtnSil_Click(object sender, EventArgs e)
        {
            if (_seciliUrunId == 0) { MessageBox.Show("Lütfen silinecek ürünü seçin."); return; }
            try
            {
                if (MessageBox.Show("Bu ürünü silmek istediğinize emin misiniz?", "Onay", MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes)
                {
                    _urunBll.DeleteProduct(_seciliUrunId);
                    VerileriYukle();
                    FormuTemizle();
                }
            }
            catch (Exception ex) { MessageBox.Show(ex.Message, "Uyarı", MessageBoxButtons.OK, MessageBoxIcon.Warning); }
        }

        
        private void FormuTemizle()
        {
            _seciliUrunId = 0;
            txtAd.Clear();
            txtFiyat.Clear();
            txtStok.Clear();
            cmbKategori.SelectedIndex = -1;
        }
    }
}