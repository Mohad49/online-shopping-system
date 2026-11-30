using System;
using System.Collections.Generic;

namespace OnlineAlisverisSistemi.Entities
{
   
    public class Siparis
    {
        public int SiparisId { get; set; }
        public int KullaniciId { get; set; }
        public DateTime SiparisTarihi { get; set; }
        public decimal ToplamTutar { get; set; }
        public string Durum { get; set; } // e.g., "Yeni", "Hazırlanıyor", "Kargolandı"
        public string Adres { get; set; }
        public string OdemeTipi { get; set; } // e.g., "KrediKartı", "KapıdaÖdeme"
        public List<Siparis_Detay> Detaylar { get; set; } = new List<Siparis_Detay>();
    }
}
