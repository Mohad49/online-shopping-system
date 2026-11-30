using System;
using System.Collections.Generic;
using OnlineAlisverisSistemi.DAL;
using OnlineAlisverisSistemi.Entities;

namespace OnlineAlisverisSistemi.BLL
{
    public class UrunBLL
    {
        private readonly UrunDAL _urunDal = new UrunDAL();
        private readonly KategoriDAL _kategoriDal = new KategoriDAL();

        public List<Urun> GetAllProducts(bool sadeceAktif = true)
        {
            try
            {
                return _urunDal.GetAll(sadeceAktif);
            }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürünler yüklenirken bir hata oluştu.", ex);
            }
        }

        public Urun GetProductById(int urunId)
        {
            if (urunId <= 0)
                throw new ArgumentException("Geçersiz ürün ID.");

            try
            {
                var urun = _urunDal.GetById(urunId);
                if (urun == null)
                    throw new InvalidOperationException($"ID={urunId} olan ürün bulunamadı.");
                return urun;
            }
            catch (ApplicationException) { throw; }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün bilgisi alınırken bir hata oluştu.", ex);
            }
        }

        public List<Urun> SearchProducts(string aramaMetni)
        {
            if (string.IsNullOrWhiteSpace(aramaMetni))
                return GetAllProducts();

            try
            {
                return _urunDal.Search(aramaMetni.Trim());
            }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün araması sırasında bir hata oluştu.", ex);
            }
        }

        public List<Kategori> GetAllKategoriler()
        {
            try
            {
                return _kategoriDal.GetAll();
            }
            catch (Exception ex)
            {
                throw new ApplicationException("Kategoriler yüklenirken bir hata oluştu.", ex);
            }
        }

        public int AddProduct(Urun urun)
        {
            Validate(urun);

            try
            {
                int yeniId = _urunDal.Insert(urun);

                if (yeniId <= 0)
                    throw new ApplicationException("Ürün eklendi ancak ID alınamadı.");

                return yeniId;
            }
            catch (ApplicationException) { throw; }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün eklenirken bir hata oluştu.", ex);
            }
        }

        public void UpdateProduct(Urun urun)
        {
            if (urun.UrunId <= 0)
                throw new ArgumentException("Güncellemek için geçerli bir ürün seçiniz.");

            Validate(urun);

            try
            {
                int etkilenen = _urunDal.Update(urun);

                if (etkilenen == 0)
                    throw new InvalidOperationException("Ürün bulunamadı veya değişiklik yapılmadı.");
            }
            catch (ApplicationException) { throw; }
            catch (InvalidOperationException) { throw; }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün güncellenirken bir hata oluştu.", ex);
            }
        }

        public void DeleteProduct(int urunId)
        {
            if (urunId <= 0)
                throw new ArgumentException("Silmek için geçerli bir ürün seçiniz.");

            try
            {
                int etkilenen = _urunDal.SoftDelete(urunId);

                if (etkilenen == 0)
                    throw new InvalidOperationException("Ürün bulunamadı veya zaten pasif durumda.");
            }
            catch (ApplicationException) { throw; }
            catch (InvalidOperationException) { throw; }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün silinirken bir hata oluştu.", ex);
            }
        }

        public void ReactivateProduct(int urunId)
        {
            if (urunId <= 0)
                throw new ArgumentException("Geçersiz ürün ID.");

            try
            {
                _urunDal.Reactivate(urunId);
            }
            catch (Exception ex)
            {
                throw new ApplicationException("Ürün aktif edilirken bir hata oluştu.", ex);
            }
        }

        private static void Validate(Urun urun)
        {
            var errors = new List<string>();

            if (string.IsNullOrWhiteSpace(urun.Ad))
                errors.Add("• Ürün adı boş bırakılamaz.");

            if (urun.Ad?.Trim().Length > 200)
                errors.Add("• Ürün adı en fazla 200 karakter olabilir.");

            if (urun.Fiyat <= 0)
                errors.Add("• Fiyat sıfırdan büyük olmalıdır.");

            if (urun.StokMiktari < 0)
                errors.Add("• Stok miktarı negatif olamaz.");

            if (urun.KategoriId <= 0)
                errors.Add("• Lütfen bir kategori seçiniz.");

            if (errors.Count > 0)
                throw new ArgumentException("Lütfen aşağıdaki hataları düzeltin:\n\n" + string.Join("\n", errors));
        }
    }
}