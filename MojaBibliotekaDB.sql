

USE master;
GO
IF EXISTS (SELECT * FROM sys.databases WHERE name = 'MojeGryDB')
BEGIN
    ALTER DATABASE MojeGryDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MojeGryDB;
END
GO
CREATE DATABASE MojeGryDB;
GO
-- PUNKT 17: 
ALTER DATABASE MojeGryDB SET ALLOW_SNAPSHOT_ISOLATION ON;
GO
USE MojeGryDB;
GO

/* 
PUNKT 2 i 3: 
*/
CREATE TABLE ProducentGier (
    ID_Producent INT PRIMARY KEY IDENTITY(1,1),
    NazwaFirmy NVARCHAR(100) NOT NULL,
    KrajPochodzenia NVARCHAR(50) DEFAULT 'Polska'
);

CREATE TABLE Platformy (
    ID_Platforma INT PRIMARY KEY IDENTITY(1,1),
    NazwaPlatformy NVARCHAR(50) NOT NULL UNIQUE,
    Firma NVARCHAR(50) DEFAULT 'Nieznana'
);

CREATE TABLE KatalogGier (
    ID_Gra INT PRIMARY KEY IDENTITY(1,1),
    Tytul NVARCHAR(200) NOT NULL,
    ID_Producent INT FOREIGN KEY REFERENCES ProducentGier(ID_Producent),
    RokWydania INT CHECK (RokWydania BETWEEN 1970 AND 2030),
    Gatunek NVARCHAR(50)
);

CREATE TABLE MojaBiblioteka (
    ID_Wpis INT PRIMARY KEY IDENTITY(1,1),
    ID_Gra INT FOREIGN KEY REFERENCES KatalogGier(ID_Gra),
    ID_Platforma INT FOREIGN KEY REFERENCES Platformy(ID_Platforma),
    DataZakupu DATE DEFAULT GETDATE(),
    CenaZakupu DECIMAL(10,2) CHECK (CenaZakupu >= 0),
    CzasGry_H INT DEFAULT 0 CHECK (CzasGry_H >= 0)
);

CREATE TABLE Osiagniecia (
    ID_Osiagniecie INT PRIMARY KEY IDENTITY(1,1),
    ID_Gra INT FOREIGN KEY REFERENCES KatalogGier(ID_Gra) ON DELETE CASCADE,
    Nazwa NVARCHAR(100) NOT NULL,
    Trudnosc INT CHECK (Trudnosc >= 1 AND Trudnosc <= 10)
);
GO

/*
PUNKT 4
*/
INSERT INTO ProducentGier (NazwaFirmy, KrajPochodzenia) VALUES 
('CD Projekt Red', 'Polska'), ('Nintendo', 'Japonia'), ('FromSoftware', 'Japonia'), ('Ubisoft', 'Francja');

INSERT INTO Platformy (NazwaPlatformy, Firma) VALUES 
('Steam', 'Valve'), ('PS4', 'Sony'), ('Switch', 'Nintendo');

INSERT INTO KatalogGier (Tytul, ID_Producent, RokWydania, Gatunek) VALUES 
('WiedŸmin 3', 1, 2015, 'RPG'), ('Cyberpunk 2077', 1, 2020, 'RPG'),
('Zelda: BotW', 2, 2017, 'Adventure'), ('Mario Odyssey', 2, 2017, 'Platformer'),
('Elden Ring', 3, 2022, 'Soulslike'), ('Dark Souls 3', 3, 2016, 'Soulslike'),
('Bloodborne', 3, 2015, 'Soulslike'), ('Mario Kart 8', 2, 2014, 'Racing'),
('Assassin Creed', 4, 2020, 'Action'), ('Far Cry 6', 4, 2021, 'Shooter');


INSERT INTO MojaBiblioteka (ID_Gra, ID_Platforma, CenaZakupu, CzasGry_H) VALUES
-- Platforma 1: Steam
(1, 1, 39.90, 150), (2, 1, 119.00, 70), (5, 1, 239.50, 110), 
(6, 1, 149.00, 45), (9, 1, 199.99, 30), (10, 1, 169.00, 15), (3, 1, 210.00, 5),
-- Platforma 2: PS4
(1, 2, 85.00, 25), (2, 2, 135.50, 10), (5, 2, 255.00, 60), 
(7, 2, 89.00, 95), (9, 2, 155.00, 40), (10, 2, 145.90, 12), (6, 2, 120.00, 8),
-- Platforma 3: Switch
(3, 3, 215.00, 185), (4, 3, 185.00, 50), (8, 3, 199.00, 310), 
(1, 3, 159.00, 20), (5, 3, 245.50, 15), (2, 3, 125.00, 5), (6, 3, 139.99, 3);
GO


SELECT 'Liczba wierszy w bibliotece' as Status, COUNT(*) as Wynik FROM MojaBiblioteka;
GO

/*
PUNKT 5:
*/
PRINT '--- Test b³êdu CHECK ---';
BEGIN TRY
    INSERT INTO KatalogGier (Tytul, RokWydania) VALUES ('B³êdna Gra', 2050); 
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() as NrBledu, ERROR_MESSAGE() as OpisBledu;
END CATCH;
GO

/* 
PUNKT 6: Indeksy
*/
CREATE NONCLUSTERED INDEX IX_Tytul ON KatalogGier(Tytul);
CREATE NONCLUSTERED INDEX IX_Cena_Incl ON MojaBiblioteka(CenaZakupu) INCLUDE (CzasGry_H);
CREATE NONCLUSTERED INDEX IX_Kombo ON MojaBiblioteka(ID_Gra, ID_Platforma);
GO

/* 
PUNKT 7, 13, 14: Widoki i Agregacje

*/
CREATE VIEW WidokRaportowy AS
SELECT g.Tytul, p.NazwaPlatformy, pub.NazwaFirmy, l.CenaZakupu
FROM MojaBiblioteka l
INNER JOIN KatalogGier g ON l.ID_Gra = g.ID_Gra
LEFT JOIN Platformy p ON l.ID_Platforma = p.ID_Platforma
INNER JOIN ProducentGier pub ON g.ID_Producent = pub.ID_Producent;
GO

CREATE VIEW WidokAgregacji AS
SELECT NazwaPlatformy, COUNT(*) as LiczbaGier, SUM(CenaZakupu) as SumaWydana
FROM WidokRaportowy
GROUP BY NazwaPlatformy
HAVING COUNT(*) > 2;
GO

-- PUNKT 7 & 14:
SELECT * FROM WidokAgregacji;
GO

/*
PUNKT 8
*/
CREATE VIEW WidokRankingowy AS
SELECT Tytul, CenaZakupu, NazwaPlatformy,
       RANK() OVER (ORDER BY CenaZakupu DESC) as RankingGlobalny,
       ROW_NUMBER() OVER (PARTITION BY NazwaPlatformy ORDER BY CenaZakupu DESC) as NumerNaPlatformie
FROM WidokRaportowy;
GO

-- PUNKT 8:
SELECT * FROM WidokRankingowy WHERE RankingGlobalny <= 10;
GO

/* 
PUNKT 9: Funkcje u¿ytkownika
*/
CREATE FUNCTION dbo.fn_Podatek (@Cena DECIMAL(10,2), @Stawka DECIMAL(4,2))
RETURNS DECIMAL(10,2) AS BEGIN RETURN @Cena * (1 + @Stawka) END;
GO

--  PUNKT 9:
SELECT Tytul, CenaZakupu, dbo.fn_Podatek(CenaZakupu, 0.23) as CenaZPodatkiem FROM WidokRaportowy;
GO

/* 
PUNKT 10: Procedura DML
*/
CREATE PROCEDURE sp_AktualizujCene
    @Tytul NVARCHAR(200), @Plat NVARCHAR(50), @NowaCena DECIMAL(10,2), @IleZmieniono INT OUTPUT
AS
BEGIN
    BEGIN TRANSACTION
    BEGIN TRY
        UPDATE MojaBiblioteka SET CenaZakupu = @NowaCena 
        WHERE ID_Gra = (SELECT ID_Gra FROM KatalogGier WHERE Tytul = @Tytul)
        AND ID_Platforma = (SELECT ID_Platforma FROM Platformy WHERE NazwaPlatformy = @Plat);
        SET @IleZmieniono = @@ROWCOUNT;
        COMMIT TRANSACTION
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION; SET @IleZmieniono = 0; THROW;
    END CATCH
END;
GO

-- PUNKT 10:
DECLARE @Licznik INT;
EXEC sp_AktualizujCene 'WiedŸmin 3', 'Steam', 49.99, @Licznik OUTPUT;
SELECT @Licznik as IleWierszyZmieniono;
GO

/* 
PUNKT 11 i 12: CTE i Konwersje
*/
CREATE VIEW WidokTechniczny AS
WITH ZwykleCTE AS (
    SELECT Tytul, CenaZakupu FROM KatalogGier g JOIN MojaBiblioteka l ON g.ID_Gra = l.ID_Gra
),
RekurencyjneCTE AS (
    SELECT 1 as Lvl, CAST('Szef' AS NVARCHAR(50)) as Nazwa
    UNION ALL
    SELECT Lvl + 1, CAST('Pracownik_' + CAST(Lvl as NVARCHAR(10)) AS NVARCHAR(50))
    FROM RekurencyjneCTE WHERE Lvl < 3
)
SELECT r.*, z.Tytul, 
       TRY_CAST('2026-02-04' AS DATE) as BezpiecznaData
FROM ZwykleCTE z CROSS JOIN RekurencyjneCTE r;
GO

--PUNKT 11 i 12:
SELECT TOP 5 * FROM WidokTechniczny;
GO

-- Punkt 21: Eksport JSON
SELECT Tytul, Gatunek FROM KatalogGier FOR JSON PATH, ROOT('BibliotekaGier');

-- Punkt 18: Diagnostyka
EXEC sp_spaceused 'MojaBiblioteka';
GO

