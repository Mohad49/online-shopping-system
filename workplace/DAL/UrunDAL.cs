using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi.DAL
{
    /// <summary>
    /// Data Access Layer for the 'urun' table.
    /// All DB communication goes through here — no SQL outside this class.
    /// </summary>
    public class UrunDAL
    {
        // ── READ ─────────────────────────────────────────────────────

        public List<Urun> GetAll(bool sadeceAktif = false)
        {
            var liste = new List<Urun>();

            const string sql = @"
                SELECT  u.urun_id, u.ad, u.aciklama, u.fiyat, u.stok,
                        u.kategori_id, k.ad AS kategori_adi,
                        u.marka, u.aktif_mi, u.eklenme_tarihi
                FROM    urun u
                LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
                WHERE   (@sadece_aktif = 0 OR u.aktif_mi = 1)
                ORDER BY u.ad;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    cmd.Parameters.AddWithValue("@sadece_aktif", sadeceAktif ? 1 : 0);

                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                            liste.Add(MapRow(reader));
                    }
                }
            }
            return liste;
        }

        public Urun GetById(int urunId)
        {
            const string sql = @"
                SELECT  u.urun_id, u.ad, u.aciklama, u.fiyat, u.stok,
                        u.kategori_id, k.ad AS kategori_adi,
                        u.marka, u.aktif_mi, u.eklenme_tarihi
                FROM    urun u
                LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
                WHERE   u.urun_id = @urun_id;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    cmd.Parameters.AddWithValue("@urun_id", urunId);

                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        return reader.Read() ? MapRow(reader) : null;
                    }
                }
            }
        }

        public List<Urun> Search(string aramaMetni)
        {
            var liste = new List<Urun>();

            const string sql = @"
                SELECT  u.urun_id, u.ad, u.aciklama, u.fiyat, u.stok,
                        u.kategori_id, k.ad AS kategori_adi,
                        u.marka, u.aktif_mi, u.eklenme_tarihi
                FROM    urun u
                LEFT JOIN kategori k ON k.kategori_id = u.kategori_id
                WHERE   u.aktif_mi = 1
                  AND   (u.ad LIKE @arama OR u.marka LIKE @arama)
                ORDER BY u.ad;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    cmd.Parameters.AddWithValue("@arama", $"%{aramaMetni}%");

                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                            liste.Add(MapRow(reader));
                    }
                }
            }
            return liste;
        }

        // ── CREATE ───────────────────────────────────────────────────

        public int Insert(Urun urun)
        {
            const string sql = @"
                INSERT INTO urun
                    (ad, aciklama, fiyat, stok, kategori_id, marka, aktif_mi, eklenme_tarihi)
                VALUES
                    (@ad, @aciklama, @fiyat, @stok, @kategori_id, @marka, @aktif_mi, SYSDATETIME());
                SELECT SCOPE_IDENTITY();";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    BindParams(cmd, urun);
                    var result = cmd.ExecuteScalar();
                    return Convert.ToInt32(result);
                }
            }
        }

        // ── UPDATE ───────────────────────────────────────────────────

        public int Update(Urun urun)
        {
            const string sql = @"
                UPDATE urun SET
                    ad           = @ad,
                    aciklama     = @aciklama,
                    fiyat        = @fiyat,
                    stok         = @stok,
                    kategori_id  = @kategori_id,
                    marka        = @marka,
                    aktif_mi     = @aktif_mi
                WHERE urun_id = @urun_id;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    BindParams(cmd, urun);
                    cmd.Parameters.AddWithValue("@urun_id", urun.UrunId);
                    return cmd.ExecuteNonQuery();
                }
            }
        }

        // ── SOFT DELETE ──────────────────────────────────────────────

        public int SoftDelete(int urunId)
        {
            const string sql = @"
                UPDATE urun
                SET    aktif_mi = 0
                WHERE  urun_id  = @urun_id;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    cmd.Parameters.AddWithValue("@urun_id", urunId);
                    return cmd.ExecuteNonQuery();
                }
            }
        }

        public int Reactivate(int urunId)
        {
            const string sql = @"
                UPDATE urun
                SET    aktif_mi = 1
                WHERE  urun_id  = @urun_id;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    cmd.Parameters.AddWithValue("@urun_id", urunId);
                    return cmd.ExecuteNonQuery();
                }
            }
        }

        // ── HELPERS ──────────────────────────────────────────────────

        private static Urun MapRow(SqlDataReader r) => new Urun
        {
            UrunId = r.GetInt32(r.GetOrdinal("urun_id")),
            Ad = r.GetString(r.GetOrdinal("ad")),
            Aciklama = r.IsDBNull(r.GetOrdinal("aciklama")) ? null : r.GetString(r.GetOrdinal("aciklama")),
            Fiyat = r.GetDecimal(r.GetOrdinal("fiyat")),
            StokMiktari = r.GetInt32(r.GetOrdinal("stok")),
            KategoriId = r.GetInt32(r.GetOrdinal("kategori_id")),
            Aktif = r.GetBoolean(r.GetOrdinal("aktif_mi")),
            OlusturmaTarihi = r.GetDateTime(r.GetOrdinal("eklenme_tarihi"))
        };

        private static void BindParams(SqlCommand cmd, Urun urun)
        {
            cmd.Parameters.AddWithValue("@ad", urun.Ad);
            cmd.Parameters.AddWithValue("@aciklama", (object)urun.Aciklama ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@fiyat", urun.Fiyat);
            cmd.Parameters.AddWithValue("@stok", urun.StokMiktari);
            cmd.Parameters.AddWithValue("@kategori_id", urun.KategoriId);
            cmd.Parameters.AddWithValue("@marka", DBNull.Value);
            cmd.Parameters.AddWithValue("@aktif_mi", urun.Aktif);
        }
    }
}