using System;

namespace OnlineAlisverisSistemi.Entities
{
  
    public class Kullanici
    {
        public int KullaniciId { get; set; }
        public string Ad { get; set; }
        public string Soyad { get; set; }
        public string Email { get; set; }
        public string SifreHash { get; set; }
        public string Telefon { get; set; }
        public string Adres { get; set; }
        public bool Aktif { get; set; }
        public DateTime KayitTarihi { get; set; }
    }
}
