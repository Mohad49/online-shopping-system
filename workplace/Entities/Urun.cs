using System;

namespace OnlineAlisverisSistemi.Entities
{
   
    public class Urun
    {
        public int UrunId { get; set; }
        public int KategoriId { get; set; }
        public string Ad { get; set; }
        public string Aciklama { get; set; }
        public decimal Fiyat { get; set; }
        public int StokMiktari { get; set; }
        public string ResimYolu { get; set; }
        public bool Aktif { get; set; }
        public DateTime OlusturmaTarihi { get; set; }
    }
}
