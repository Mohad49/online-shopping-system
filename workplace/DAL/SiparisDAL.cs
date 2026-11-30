using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi.DAL
{
    public class SiparisDAL
    {
        public List<Siparis> GetAll()
        {
            var liste = new List<Siparis>();

            const string sql = @"
                SELECT  s.siparis_id,
                        s.kullanici_id,
                        ku.ad + ' ' + ku.soyad  AS musteri_adi,
                        s.siparis_tarihi,
                        s.toplam_tutar,
                        s.durum,
                        s.teslimat_adresi
                FROM    siparis s
                INNER JOIN kullanici ku ON ku.kullanici_id = s.kullanici_id
                ORDER BY s.siparis_tarihi DESC;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            using (SqlCommand cmd = DbConnection.CreateCommand(sql))
            {
                cmd.Connection = conn;
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    while (r.Read())
                    {
                        liste.Add(new Siparis
                        {
                            SiparisId = r.GetInt32(r.GetOrdinal("siparis_id")),
                            KullaniciId = r.GetInt32(r.GetOrdinal("kullanici_id")),
                            SiparisTarihi = r.GetDateTime(r.GetOrdinal("siparis_tarihi")),
                            ToplamTutar = r.GetDecimal(r.GetOrdinal("toplam_tutar")),
                            Durum = r.GetString(r.GetOrdinal("durum")),
                            Adres = r.GetString(r.GetOrdinal("teslimat_adresi")),
                            OdemeTipi = r.GetString(r.GetOrdinal("musteri_adi")) // müşteri adını burada taşıyoruz
                        });
                    }
                }
            }
            return liste;
        }

        public void UpdateDurum(int siparisId, string yeniDurum)
        {
            const string sql = @"
                UPDATE siparis SET durum = @durum
                WHERE siparis_id = @siparis_id;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            using (SqlCommand cmd = DbConnection.CreateCommand(sql))
            {
                cmd.Connection = conn;
                cmd.Parameters.AddWithValue("@durum", yeniDurum);
                cmd.Parameters.AddWithValue("@siparis_id", siparisId);
                cmd.ExecuteNonQuery();
            }
        }
    }
}