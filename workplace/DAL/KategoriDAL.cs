using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi.DAL
{
    /// <summary>
    /// Data Access Layer for the 'kategori' table.
    /// </summary>
    public class KategoriDAL
    {
        public List<Kategori> GetAll()
        {
            var liste = new List<Kategori>();

            const string sql = @"
                SELECT  kategori_id, ad
                FROM    kategori 
                ORDER BY ad;";

            using (SqlConnection conn = DbConnection.GetOpenConnection())
            {
                using (SqlCommand cmd = DbConnection.CreateCommand(sql))
                {
                    cmd.Connection = conn;
                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            liste.Add(new Kategori
                            {
                                KategoriId = reader.GetInt32(reader.GetOrdinal("kategori_id")),
                                Ad = reader.GetString(reader.GetOrdinal("ad"))
                            });
                        }
                    }
                }
            }
            return liste;
        }
    }
}