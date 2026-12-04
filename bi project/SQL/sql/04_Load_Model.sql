USE US_Housing_DW;
SET XACT_ABORT ON;
BEGIN TRAN;

DELETE FROM dbo.Rates_Weekly;
DELETE FROM dbo.Mortgage_Risk;
DELETE FROM dbo.HPI_State;
DELETE FROM dbo.DimQuarter;

WITH States AS (
    SELECT DISTINCT GEOID,GEONAME FROM stg.Mortgage_Performance
)
UPDATE d SET StateName=s.GEONAME FROM dbo.DimState d
JOIN States s ON s.GEOID=d.StateCode;

INSERT dbo.DimState
SELECT DISTINCT s.GEOID,s.GEONAME FROM stg.Mortgage_Performance s
WHERE NOT EXISTS (SELECT 1 FROM dbo.DimState d WHERE d.StateCode=s.GEOID);

WITH Quarters AS (
    SELECT CAST('20020101' AS date) AS StartDate
    UNION ALL
    SELECT DATEADD(quarter,1,StartDate) FROM Quarters
    WHERE StartDate < '20161001'
)
INSERT dbo.DimQuarter
SELECT CONCAT(YEAR(StartDate),'Q',DATEPART(quarter,StartDate)),
       YEAR(StartDate),DATEPART(quarter,StartDate),
       StartDate,DATEADD(day,-1,DATEADD(quarter,1,StartDate))
FROM Quarters;

INSERT dbo.HPI_State
SELECT state,yr,qtr,index_nsa,index_sa,Warning,CONCAT(yr,'Q',qtr)
FROM stg.HPI_PO_State;

INSERT dbo.Mortgage_Risk
SELECT GEOID,[YEAR],[QUARTER],PERIOD,
       MAX(CASE WHEN SERIESID='P90DL' THEN VALUE1 END),
       MAX(CASE WHEN SERIESID='PFORECL' THEN VALUE1 END)
FROM stg.Mortgage_Performance
WHERE MARKET='All Mortgages' AND SUPPRESSED=0
  AND SERIESID IN ('P90DL','PFORECL')
GROUP BY GEOID,[YEAR],[QUARTER],PERIOD;

INSERT dbo.Rates_Weekly
SELECT r.observation_date,r.MORTGAGE30US,q.PERIOD
FROM stg.Mortgage_Rates r JOIN dbo.DimQuarter q
ON r.observation_date BETWEEN q.QuarterStart AND q.QuarterEnd;

IF (SELECT COUNT(*) FROM dbo.DimState) <> 51
OR (SELECT COUNT(*) FROM dbo.DimQuarter) <> 60
OR (SELECT COUNT(*) FROM dbo.HPI_State) <> 3060
OR (SELECT COUNT(*) FROM dbo.Mortgage_Risk) <> 3060
OR (SELECT COUNT(*) FROM dbo.Rates_Weekly) <> 783
    THROW 51000, 'Unexpected model row count', 1;

COMMIT;