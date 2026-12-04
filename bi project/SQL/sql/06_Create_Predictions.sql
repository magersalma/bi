USE US_Housing_DW;
GO
CREATE TABLE dbo.MLPredictions (
    StateCode char(2) NOT NULL REFERENCES dbo.DimState(StateCode),
    OriginPeriod char(6) NOT NULL,
    TargetPeriod char(6) NOT NULL,
    HPI_Origin decimal(15,8) NOT NULL,
    Actual_HPI_SA decimal(15,8) NULL,
    Pred_HPI_SA decimal(15,8) NOT NULL,
    Baseline_HPI_SA decimal(15,8) NOT NULL,
    RowType varchar(8) NOT NULL,
    PRIMARY KEY (StateCode,TargetPeriod),
    CHECK ((RowType='Test' AND Actual_HPI_SA IS NOT NULL)
        OR (RowType='Forecast' AND Actual_HPI_SA IS NULL))
);