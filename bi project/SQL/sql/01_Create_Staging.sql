IF DB_ID(N'US_Housing_DW') IS NULL
 EXEC(N'CREATE DATABASE US_Housing_DW');
GO
USE US_Housing_DW;
GO
IF SCHEMA_ID(N'stg') IS NULL EXEC(N'CREATE SCHEMA stg');
GO
CREATE TABLE stg.HPI_PO_State (
 state char(2) NOT NULL, yr smallint NOT NULL, qtr tinyint NOT NULL,
 index_nsa decimal(9,2) NOT NULL, index_sa decimal(9,2) NOT NULL,
 Warning nvarchar(160) NULL,
 PRIMARY KEY (state,yr,qtr),
 CHECK (yr BETWEEN 2002 AND 2016 AND qtr BETWEEN 1 AND 4)
);
CREATE TABLE stg.Mortgage_Performance (
 [SOURCE] varchar(16) NOT NULL, FREQUENCY varchar(16) NOT NULL,
 GEOLEVEL varchar(16) NOT NULL, GEOID char(2) NOT NULL,
 GEONAME nvarchar(80) NOT NULL, MARKET varchar(80) NOT NULL,
 PERIOD char(6) NOT NULL, [YEAR] smallint NOT NULL,
 [QUARTER] tinyint NOT NULL, [MONTH] tinyint NOT NULL,
 SUPPRESSED bit NOT NULL, SERIESID varchar(16) NOT NULL,
 VALUE1 decimal(9,2) NULL,
 PRIMARY KEY (GEOID,MARKET,SERIESID,PERIOD),
 CHECK ([YEAR] BETWEEN 2002 AND 2016 AND [QUARTER] BETWEEN 1 AND 4),
 CHECK ([MONTH] = 3 * [QUARTER]),
 CHECK (PERIOD = CONCAT([YEAR],'Q',[QUARTER])),
 CHECK (SUPPRESSED = 0 OR VALUE1 IS NULL)
);
CREATE TABLE stg.Mortgage_Rates (
 observation_date date PRIMARY KEY, MORTGAGE30US decimal(9,2) NOT NULL,
 CHECK (observation_date >= '20020101' AND observation_date < '20170101')
);