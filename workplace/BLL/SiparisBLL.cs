using System;
using System.Collections.Generic;
using OnlineAlisverisSistemi.DAL;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi.BLL
{
    public class SiparisBLL
    {
        private readonly SiparisDAL _dal = new SiparisDAL();

        private static readonly string[] DurumListesi =
        {
            "Beklemede", "Onaylandi", "Hazirlaniyor",
            "Kargoya Verildi", "Teslim Edildi", "Iptal Edildi"
        };

        public List<Siparis> GetAll()
        {
            try { return _dal.GetAll(); }
            catch (Exception ex) { throw new ApplicationException("Siparişler yüklenemedi.", ex); }
        }

        public string[] GetDurumListesi() => DurumListesi;

        public void DurumGuncelle(int siparisId, string yeniDurum)
        {
            if (siparisId <= 0)
                throw new ArgumentException("Geçersiz sipariş ID.");
            if (string.IsNullOrWhiteSpace(yeniDurum))
                throw new ArgumentException("Durum boş olamaz.");
            try { _dal.UpdateDurum(siparisId, yeniDurum); }
            catch (Exception ex) { throw new ApplicationException("Durum güncellenemedi.", ex); }
        }
    }
}