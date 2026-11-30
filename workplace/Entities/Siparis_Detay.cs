using System;

namespace OnlineAlisverisSistemi.Entities
{
    /// <summary>
    /// Order detail entity
    /// </summary>
    public class Siparis_Detay
    {
        public int SiparisDetayId { get; set; }
        public int SiparisId { get; set; }
        public int UrunId { get; set; }
        public int Adet { get; set; }
        public decimal BirimFiyat { get; set; }
        public decimal AraToplam => Adet * BirimFiyat;
    }
}