-- Run through SQLCMD by setup.ps1 or setup.sh. Safe to re-run.
-- BackupPath is the path as seen by the SQL Server process.
IF DB_ID(N'AdventureWorks2022') IS NULL
BEGIN
    DECLARE @BackupPath nvarchar(4000) = N'$(BackupPath)';
    DECLARE @DataFile nvarchar(4000) = CONCAT(CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultDataPath')), N'AdventureWorks2022.mdf');
    DECLARE @LogFile nvarchar(4000) = CONCAT(CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultLogPath')), N'AdventureWorks2022_log.ldf');
    RESTORE DATABASE AdventureWorks2022
    FROM DISK = @BackupPath
    WITH MOVE N'AdventureWorks2022'     TO @DataFile,
         MOVE N'AdventureWorks2022_log' TO @LogFile,
         RECOVERY;
END
GO
ALTER DATABASE AdventureWorks2022 SET COMPATIBILITY_LEVEL = 170;
GO
IF DB_ID(N'Dp800Lab') IS NULL
    CREATE DATABASE Dp800Lab;
GO
ALTER DATABASE Dp800Lab SET COMPATIBILITY_LEVEL = 170;
GO
SELECT name, compatibility_level FROM sys.databases WHERE name IN (N'AdventureWorks2022', N'Dp800Lab');
GO
