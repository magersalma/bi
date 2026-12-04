USE US_Housing_DW;
SELECT h.PERIOD, h.index_sa AS HPI_SA,
       m.P90DL_pct AS Delinq_90plus,
       m.PFORECL_pct AS Foreclosure_related
FROM dbo.HPI_State h
JOIN dbo.Mortgage_Risk m ON m.State = h.state AND m.PERIOD = h.PERIOD
WHERE h.state = 'NV' AND h.PERIOD IN ('2007Q4','2008Q4')
ORDER BY h.PERIOD;

USE US_Housing_DW;
WITH Change AS (
    SELECT h.PERIOD, h.state,
           CAST(h.index_sa AS float)/NULLIF(h0.index_sa,0)-1 AS HpiYoY,
           m.P90DL_pct-m0.P90DL_pct AS LateYoYpp
    FROM dbo.HPI_State h
    JOIN dbo.DimQuarter q ON q.PERIOD=h.PERIOD
    JOIN dbo.DimQuarter q0 ON q0.QuarterStart=DATEADD(year,-1,q.QuarterStart)
    JOIN dbo.HPI_State h0 ON h0.state=h.state AND h0.PERIOD=q0.PERIOD
    JOIN dbo.Mortgage_Risk m ON m.State=h.state AND m.PERIOD=q.PERIOD
    JOIN dbo.Mortgage_Risk m0 ON m0.State=h.state AND m0.PERIOD=q0.PERIOD
    WHERE h.PERIOD IN ('2007Q4','2008Q4','2009Q4','2012Q4','2016Q4')
)
SELECT PERIOD, COUNT(*) AS Markets,
       SUM(CASE WHEN HpiYoY<0 AND LateYoYpp>0 THEN 1 ELSE 0 END) AS Flagged
FROM Change GROUP BY PERIOD ORDER BY PERIOD;