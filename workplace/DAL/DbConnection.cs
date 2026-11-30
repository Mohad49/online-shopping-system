using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace OnlineAlisverisSistemi.DAL
{
    
    public static class DbConnection
    {
        private static readonly string _connectionString;

        static DbConnection()
        {
            try
            {
                
                _connectionString = ConfigurationManager.ConnectionStrings["OnlineAlisverisSistemi"]?.ConnectionString;
                if (string.IsNullOrWhiteSpace(_connectionString))
                {
                    throw new ConfigurationErrorsException("Connection string 'OnlineAlisverisSistemi' is missing or empty in configuration.");
                }
            }
            catch (Exception ex)
            {
                
                throw new Exception("Database configuration error: " + ex.Message, ex);
            }
        }

       
        public static SqlConnection GetOpenConnection()
        {
            try
            {
                var conn = new SqlConnection(_connectionString);
                conn.Open();
                return conn;
            }
            catch (SqlException sqlEx)
            {
                
                throw new Exception("Veritabanına bağlanırken hata oluştu. Lütfen bağlantı ayarlarını kontrol edin.", sqlEx);
            }
            catch (Exception ex)
            {
                throw new Exception("Beklenmeyen bir hata oluştu: " + ex.Message, ex);
            }
        }

        
        public static SqlCommand CreateCommand(string commandText, CommandType commandType = CommandType.Text, int? commandTimeoutSeconds = null)
        {
            var cmd = new SqlCommand
            {
                CommandText = commandText,
                CommandType = commandType
            };

            if (commandTimeoutSeconds.HasValue)
            {
                cmd.CommandTimeout = commandTimeoutSeconds.Value;
            }

            return cmd;
        }

        
        public static void SafeClose(SqlConnection connection)
        {
            if (connection == null) return;

            try
            {
                if (connection.State != ConnectionState.Closed)
                {
                    connection.Close();
                }
                connection.Dispose();
            }
            catch
            {
                
            }
        }
    }
}
