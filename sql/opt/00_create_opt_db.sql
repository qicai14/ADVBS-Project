/* =====================================================================
   opt/00_create_opt_db.sql  -  GSHG_OPT, the separate optimisation database
   Owner: Lim Qi Cai (shared base script, group work; only Lim edits it)
   Decision D13 (lecture 29 Oct: "use a separate database to simulate"
   the optimisation strategy).

   GSHG_OPT is a copy of the base database GSHG exactly as
   sql/01_tables.sql and sql/02_data.sql build it, so the schema and the
   demo rows are the same scripts, not a second copy of them. Then
   sql/opt/01_volume_data.sql adds about 2,000 generated past stays to
   GSHG_OPT only: optimisation shows only on big tables (lecture 9 Dec),
   while the base GSHG keeps the readable 10-20 row demo data (15 Oct,
   29 Oct). Each member then simulates their W10 strategy in GSHG_OPT
   with M#_<area>/M#_optimisation.sql and records before/after evidence.

   Run order:
     1. sql/01_tables.sql, sql/02_data.sql   (fresh GSHG, no member objects)
     2. this script                          (GSHG -> GSHG_OPT)
     3. sql/opt/01_volume_data.sql           (volume rows into GSHG_OPT)
     4. M#_<area>/M#_optimisation.sql             (each member's strategy)
   Then carry on with the member objects and tests on GSHG as usual.

   How: BACKUP GSHG (COPY_ONLY, so normal backups are not affected) to
   the server's default backup folder and RESTORE it under the new name,
   moving the files to the server's default data and log folders. Works
   the same in SSMS on Windows and in sqlcmd on Docker (no file paths
   are typed; SQL Server supplies them).
   Rerunnable: drops GSHG_OPT first.
   ===================================================================== */

USE master;
GO
SET NOCOUNT ON;

IF DB_ID(N'GSHG') IS NULL
    RAISERROR('GSHG does not exist. Run sql/01_tables.sql and sql/02_data.sql first.', 16, 1);
ELSE IF COL_LENGTH(N'GSHG.dbo.STAY', N'hotel_id') IS NOT NULL
    RAISERROR('GSHG already has member objects (STAY.hotel_id from M1_objects.sql). Run sql/01_tables.sql and sql/02_data.sql again, then this script, so GSHG_OPT starts from the normalised base.', 16, 1);
ELSE
BEGIN
    DECLARE @data_dir NVARCHAR(260) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(260)),
            @log_dir  NVARCHAR(260) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')  AS NVARCHAR(260)),
            @data_name SYSNAME, @log_name SYSNAME, @sql NVARCHAR(MAX);

    SELECT @data_name = name FROM sys.master_files WHERE database_id = DB_ID(N'GSHG') AND type = 0;
    SELECT @log_name  = name FROM sys.master_files WHERE database_id = DB_ID(N'GSHG') AND type = 1;

    IF DB_ID(N'GSHG_OPT') IS NOT NULL
    BEGIN
        ALTER DATABASE GSHG_OPT SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
        DROP DATABASE GSHG_OPT;
    END;

    BACKUP DATABASE GSHG TO DISK = N'GSHG_opt_seed.bak' WITH COPY_ONLY, INIT, FORMAT;

    SET @sql = N'RESTORE DATABASE GSHG_OPT FROM DISK = N''GSHG_opt_seed.bak'' WITH '
             + N'MOVE N''' + @data_name + N''' TO N''' + @data_dir + N'GSHG_OPT.mdf'', '
             + N'MOVE N''' + @log_name  + N''' TO N''' + @log_dir  + N'GSHG_OPT_log.ldf'', '
             + N'REPLACE, RECOVERY;';
    EXEC sys.sp_executesql @sql;

    PRINT 'GSHG_OPT created from GSHG. Next: sql/opt/01_volume_data.sql';
END;
GO
