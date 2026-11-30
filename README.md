# Online Shopping System (Windows Forms, 3-tier)

A desktop back-office application for an online store, built with C# Windows Forms on a classic **3-tier architecture** (UI → BLL → DAL) with ADO.NET and **Microsoft SQL Server**. It covers product management, order tracking and reporting, backed by a fully scripted database with views, stored procedures and sample data.

| Main menu | Reports |
|---|---|
| ![Main menu](docs/main-menu.png) | ![Reports](docs/reports.png) |

## Features
- **Product management:** add, update, delete (soft delete via an active flag) and search products with category, brand, price and stock
- **Order management:** list orders and move them through six statuses (Beklemede → Onaylandı → Hazırlanıyor → Kargoya Verildi → Teslim Edildi / İptal Edildi)
- **Reports:** best-selling products and a customer report with spending-based segments (Standart, Bronz, Gümüş, Altın, VIP)
- Input validation and friendly error handling in the business layer; all SQL stays in the data layer

## Architecture
```
workplace/
  Entities/   # Urun, Kategori, Kullanici, Siparis, Siparis_Detay
  DAL/        # ADO.NET data access (UrunDAL, SiparisDAL, KategoriDAL, DbConnection)
  BLL/        # business rules and validation (UrunBLL, SiparisBLL)
  Form*.cs    # Windows Forms UI (menu, products, orders, reports)
database/
  schema_and_seed.sql
```

## Database
`database/schema_and_seed.sql` creates the `OnlineAlisverisSistemi` database (Turkish_CI_AS collation) with:
- 5 tables (`kategori`, `urun`, `kullanici`, `siparis`, `siparis_detay`) and 6 non-clustered indexes
- Sample data: 20 categories, 100 users, 100 products, 100 orders and 100+ order lines
- 2 views: `vw_en_cok_satan_urunler`, `vw_kategori_ciro_raporu`
- 3 stored procedures: `sp_siparis_olustur` (creates an order and decrements stock), `sp_urun_yonet` (multi-purpose product CRUD), `sp_musteri_raporu` (customer report with date and spending filters)
- Example JOIN queries and test calls

![ER diagram](docs/er-diagram.png)

## Getting started
**Requirements:** Windows, Visual Studio 2022+, .NET 8 SDK, SQL Server (Express is enough).

1. Run `database/schema_and_seed.sql` in SQL Server Management Studio.
   > ⚠️ The script **drops and recreates** a database named `OnlineAlisverisSistemi` if it already exists.
2. Check the connection string in `workplace/App.config` (default: `localhost`, Windows authentication). Adjust the server name for a named instance such as `.\SQLEXPRESS`.
3. Open `workplace.sln` in Visual Studio and press **F5**.

## Tech stack
C# · .NET 8 · Windows Forms · ADO.NET (`System.Data.SqlClient`) · Microsoft SQL Server (T-SQL)

## Author
Mohammad Abu Odeh · [GitHub](https://github.com/Mohad49)
