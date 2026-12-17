USE [tagnet]
GO

/****** Object:  StoredProcedure [dbo].[tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR ]    Script Date: 4/1/2026 6:28:25 PM ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO





ALTER PROCEDURE [dbo].[tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR ]
	@sp VARCHAR(30),
	@year VARCHAR(4),
	@partnerId int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
		SET NOCOUNT ON;
		Declare @dtStart   date,
				@dtEnd     date,
				@dysDec int,
				@dysJan int,
				@dysFeb int,
				@dysMar int,
				@dysApr int,
				@dysMay int,
				@dysJun int,
				@dysJul int,
				@dysAug int,
				@dysSep int,
				@dysOct int,
				@dysNov int,
				@dysDec_ int,
				@dysJan_ int,
				@dysFeb_ int,
				@dysMar_ int,
				@dysApr_ int,
				@dysMay_ int,
				@dysJun_ int,
				@dysJul_ int,
				@dysAug_ int,
				@dysSep_ int,
				@dysOct_ int,
				@dysNov_ int,
				@dysDec__ int,
				@dysJan__ int,
				@dysFeb__ int,
				@dysMar__ int,
				@dysApr__ int,
				@dysMay__ int,
				@dysJun__ int,
				@dysJul__ int,
				@dysAug__ int,
				@dysSep__ int,
				@dysOct__ int,
				@dysNov__ int,
				@dysDec___ int,
				@dysJan___ int,
				@dysFeb___ int,
				@dysMar___ int,
				@dysApr___ int,
				@dysMay___ int,
				@dysJun___ int,
				@dysJul___ int,
				@dysAug___ int,
				@dysSep___ int,
				@dysOct___ int,
				@dysNov___ int,
				@dysDec____ int,
				@dysJan22 INT,
				@dysFeb22 INT,
				@dysMar22 INT,
				@dysApr22 INT,
				@dysMay22 INT,
				@dysJun22 INT,
				@dysJul22 INT,
				@dysAug22 INT,
				@dysSep22 INT,
		        @dysOct22 INT,
				@dysNov22 INT,
				@dysDec22 INT,
				@dysJan23 INT,
				@dysFeb23 INT,
				@dysMar23 INT,
				@dysApr23 INT,
				@dysMay23 INT,
				@dysJun23 INT,
				@dysJul23 INT,
				@dysAug23 INT,
				@dysSep23 INT,
				@dysOct23 INT,
				@dysNov23 INT,
				@dysDec23 INT,
				@dysJan24 INT,
				@dysFeb24 INT,
				@dysMar24 INT,
				@dysApr24 INT,
				@dysMay24 INT,
				@dysJun24 INT,
				@dysJul24 INT,
				@dysAug24 INT,
                @dysSep24 INT,
				@dysOct24 INT,
                @dysNov24 INT,
                @dysDec24 INT,
                @dysJan25 INT,
                @dysFeb25 INT,
                @dysMar25 INT,
                @dysApr25 INT,
				@dysMAY25 INT,
				@dysJUN25 INT,
				@dysJUL25 INT,
				@dysAUG25 INT,
				@dysSEP25 INT,
				@dysOCT25 INT,
				@dysNOV25 INT,
				@dysDEC25 INT,
				@dysJAN26 INT,
				@dysFEB26 INT,
				@dysMAR26 INT,
				@dysAPR26 INT,
				@dysMAY26 INT,
				@dysJUN26 INT,
				@dysJUL26 INT,
				@ServiceLevel varchar(50)

		DECLARE @gridResult table (
			xyear nvarchar(50),
			xmonth nvarchar(50),
			serialNumber nvarchar(50),
			pro nvarchar(50),
			spdelivery nvarchar(50),
			servicelevel varchar(50),
			SKU nvarchar(50),
			StartDate datetime,
			ShippedDate datetime,
			Dec int,
			Jan int,
			Feb int,
			Mar int,
			Apr int,
			May int,
			Jun int,
			Jul int,
			Aug int,
			Sep int,
			Oct int,
			Nov int,
			Dec_ int,
			Jan_ int,
			Feb_ int,
			Mar_ int,
			Apr_ int,
			May_ int,
			Jun_ int,
			Jul_ int,
			Aug_ int,
			Sep_ int,
			Oct_ int,
			Nov_ int,
			Dec__ int,
			Jan__ int,
			Feb__ int,
			Mar__ int,
			Apr__ int,
			May__ int,
			Jun__ int,
			Jul__ int,
			Aug__ int,
			Sep__ int,
			Oct__ int,
			Nov__ int,
			Dec___ int,
			Jan___ int,
			Feb___ int,
			Mar___ int,
			Apr___ int,
			May___ int,
			Jun___ int,
			Jul___ int,
			Aug___ int,
			Sep___ int,
			Oct___ int,
			Nov___ int,
			Dec____ int,
			Jan22 INT,
			Feb22 INT,
			Mar22 INT,
			Apr22 INT,
			May22 INT,
			Jun22 INT,
			Jul22 INT,
			Aug22 INT,
			Sep22 INT,
			Oct22 INT,
			Nov22 INT,
			Dec22 INT,
			Jan23 INT,
			Feb23 INT,
			Mar23 INT,
			Apr23 INT,
			May23 INT,
			Jun23 INT,
			Jul23 INT,
			Aug23 INT,
			Sep23 INT,
			Oct23 INT,
			Nov23 INT,
			Dec23 INT,
			Jan24 INT,
			Feb24 INT,
			Mar24 INT,
			Apr24 INT,
			May24 INT,
			Jun24 INT,
			Jul24 INT,
			Aug24 INT,
            Sep24 INT,
			Oct24 INT,
            Nov24 INT,
            Dec24 INT,
            Jan25 INT,
            Feb25 INT,
            Mar25 INT,
            Apr25 INT,
			may25 INT,
			JUN25 INT,
			Jul25 INT,
			AUG25 INT,
			SEP25 INT,
			OCT25 INT,
			NOV25 INT,
			DEC25 INT,
			JAN26 INT,
			FEB26 INT,
			MAR26 INT,
			APR26 INT,
			MAY26 INT,
			JUN26 INT,
			JUL26 INT,
			TotalStorageDys int,
			BillableDays int,
			PK int IDENTITY(1,1))

		DECLARE @daysBetween table (
		Year int,
		Month int,
		Day int,
		PK int IDENTITY(1,1))

		INSERT INTO @gridResult
		SELECT
			DATEPART(YEAR, Inv.CreatedDate) as xyear,
			DATEPART(MONTH, Inv.CreatedDate) as xmonth,
			Det.SerialNumber,
			Det.PartnerPrimaryOrderID,
			'',
			'',
			Inv.SKU,
			CONVERT(date, Inv.CreatedDate) as StartDate,
			CONVERT(date, Det.ShippedDate) as ShippedDate,
			0 as Dec,

			0 as Jan,
			0 as Feb,
			0 as Mar,
			0 as Apr,
			0 as May,
			0 as Jun,
			0 as Jul,
			0 as Aug,
			0 as Sep,
			0 as Oct,
			0 as Nov,
			0 as Dec_,

			0 as Jan_,
			0 as Feb_,
			0 as Mar_,
			0 as Apr_,
			0 as May_,
			0 as Jun_,
			0 as Jul_,
			0 as Aug_,
			0 as Sep_,
			0 as Oct_,
			0 as Nov_,
			0 as Dec__,

			0 as Jan__,
			0 as Feb__,
			0 as Mar__,
			0 as Apr__,
			0 as May__,
			0 as Jun__,
			0 as Jul__,
			0 as Aug__,
			0 as Sep__,
			0 as Oct__,
			0 as Nov__,
			0 as Dec___,

			0 as Jan___,
			0 as Feb___,
			0 as Mar___,
			0 as Apr___,
			0 as May___,
			0 as Jun___,
			0 as Jul___,
			0 as Aug___,
			0 as Sep___,
			0 as Oct___,
			0 as Nov___,
			0 as Dec____,
			0 AS Jan22,
			0 AS Feb22,
			0 AS Mar22,
			0 AS Apr22,
			0 AS May22,
			0 AS Jun22,
			0 AS Jul22,
			0 AS Aug22,
			0 AS Sep22,
			0 AS Oct22,
			0 AS Nov22,
			0 AS Dec22,
			0 AS Jan23,
			0 AS Feb23,
			0 AS Mar23,
			0 AS Apr23,
			0 AS May23,
			0 AS Jun23,
			0 AS Jul23,
			0 AS Aug23,
			0 AS Sep23,
			0 AS Oct23,
			0 AS Nov23,
			0 AS Dec23,
			0 AS Jan24,
			0 AS Feb24,
			0 AS Mar24,
			0 AS Apr24,
			0 AS May24,
			0 AS Jun24,
			0 AS Jul24,
			0 AS Aug24,
            0 as Sep24,
			0 as Oct24,
            0 as Nov24,
            0 as Dec24,
            0 as Jan25,
            0 as Feb25,
            0 as Mar25,
            0 as Apr25,
			0 as MAY25,
			0 as JUN25,
			0 as Jul25,
			0 as AUG25,
			0 as SEP25,
			0 as OCT25,
			0 as NOV25,
			0 as DEC25, 
			0 as JAN26, 
			0 as FEB26,
			0 as MAR26,
			0 as APR26,
			0 as MAY26,
			0 as JUN26,
			0 as JUL26,
			datediff(day,Inv.CreatedDate, IIF (Det.ShippedDate is null, getdate() , Det.ShippedDate ) ) as TotalStorageDys,
			IIF (datediff(day,Inv.CreatedDate, IIF (Det.ShippedDate is null, getdate(), Det.ShippedDate ) ) > 14 ,
					datediff(day,Inv.CreatedDate, IIF (Det.ShippedDate is null, getdate(), Det.ShippedDate ) ) - 14,
					0 )  as BillableDys
		FROM    tagnet_SKUInventory AS Inv INNER JOIN
				tagnet_SKUInventoryDetail AS Det ON Inv.RecId = Det.RecId
		WHERE
			(Inv.ServiceProviderID = @sp)
			AND  PartnerId = @partnerId
			AND RemovedDate is NULL
            AND Inv.CreatedDate >'2019-07-01 00:00:00.000'
			AND YEAR(Inv.CreatedDate) =@year
			--AND (DATEPART(MONTH,  Inv.CreatedDate) =  @m)
		ORDER BY xYEAR, xMONTH
		--select * from @gridResult
		--select * from @gridResult
		DECLARE @pk int
		SET @pk = 1

		Declare @SerialNumber nvarchar(50)
		Declare @PRO nvarchar(50)

		DECLARE @maxPK int;
		SELECT @maxPK = MAX(PK) From @gridResult

		PRINT @maxPK
		WHILE @pk <= @maxPK
		BEGIN
			SELECT  @dtStart = StartDate,
			@dtEnd = ShippedDate,
			@SerialNumber = SerialNumber,
			@PRO=pro
			FROM @gridResult
			WHERE PK = @pk

			PRINT  @pk


			if @dtEnd is null SET @dtEnd = getdate();

			while(@dtStart <= @dtEnd)
			BEGIN

				insert into @daysBetween
				VALUES(
				DATEPART(YEAR, @dtStart),
				DATEPART(MONTH, @dtStart),
				DATEPART(DAY, @dtStart)
				)
				SET @dtStart = DATEADD(day, 1, @dtStart)
			END
			--if 'V85020011' = @SerialNumber select * from @daysBetween

			--select @dysDec = Count(*) from @daysBetween where Year = 2017 AND Month = 12
			--select @dysJan = Count(*) from @daysBetween where Year = 2018 AND Month = 1
			--select @dysFeb = Count(*) from @daysBetween where Year = 2018 AND Month = 2
			--select @dysMar = Count(*) from @daysBetween where Year = 2018 AND Month = 3
			--select @dysApr = Count(*) from @daysBetween where Year = 2018 AND Month = 4
			--select @dysMay = Count(*) from @daysBetween where Year = 2018 AND Month = 5
			--select @dysJun = Count(*) from @daysBetween where Year = 2018 AND Month = 6
			--select @dysJul = Count(*) from @daysBetween where Year = 2018 AND Month = 7
			--select @dysAug = Count(*) from @daysBetween where Year = 2018 AND Month = 8
			--select @dysSep = Count(*) from @daysBetween where Year = 2018 AND Month = 9
			--select @dysOct = Count(*) from @daysBetween where Year = 2018 AND Month = 10
			--select @dysNov = Count(*) from @daysBetween where Year = 2018 AND Month = 11
			--select @dysDec_ = Count(*) from @daysBetween where Year = 2018 AND Month = 12
			select @dysJan_ = Count(*) from @daysBetween where Year = 2019 AND Month = 1
			select @dysFeb_ = Count(*) from @daysBetween where Year = 2019 AND Month = 2
			select @dysMar_ = Count(*) from @daysBetween where Year = 2019 AND Month = 3
			select @dysApr_ = Count(*) from @daysBetween where Year = 2019 AND Month = 4
			select @dysMay_ = Count(*) from @daysBetween where Year = 2019 AND Month = 5
			select @dysJun_ = Count(*) from @daysBetween where Year = 2019 AND Month = 6
			select @dysJul_ = Count(*) from @daysBetween where Year = 2019 AND Month = 7
			select @dysAug_ = Count(*) from @daysBetween where Year = 2019 AND Month = 8
			select @dysSep_ = Count(*) from @daysBetween where Year = 2019 AND Month = 9
			select @dysOct_ = Count(*) from @daysBetween where Year = 2019 AND Month = 10
			select @dysNov_ = Count(*) from @daysBetween where Year = 2019 AND Month = 11
			select @dysDec__ = Count(*) from @daysBetween where Year = 2019 AND Month = 12
			select @dysJan__ = Count(*) from @daysBetween where Year = 2020 AND Month = 1
			select @dysFeb__ = Count(*) from @daysBetween where Year = 2020 AND Month = 2
			select @dysMar__ = Count(*) from @daysBetween where Year = 2020 AND Month = 3
			select @dysApr__ = Count(*) from @daysBetween where Year = 2020 AND Month = 4
			select @dysMay__ = Count(*) from @daysBetween where Year = 2020 AND Month = 5
			select @dysJun__ = Count(*) from @daysBetween where Year = 2020 AND Month = 6
			select @dysJul__ = Count(*) from @daysBetween where Year = 2020 AND Month = 7
			select @dysAug__ = Count(*) from @daysBetween where Year = 2020 AND Month = 8
			select @dysSep__ = Count(*) from @daysBetween where Year = 2020 AND Month = 9
			select @dysOct__ = Count(*) from @daysBetween where Year = 2020 AND Month = 10
			select @dysNov__ = Count(*) from @daysBetween where Year = 2020 AND Month = 11
			select @dysDec___ = Count(*) from @daysBetween where Year = 2020 AND Month = 12
			select @dysJan___ = Count(*) from @daysBetween where Year = 2021 AND Month = 1
			select @dysFeb___ = Count(*) from @daysBetween where Year = 2021 AND Month = 2
			select @dysMar___ = Count(*) from @daysBetween where Year = 2021 AND Month = 3
			select @dysApr___ = Count(*) from @daysBetween where Year = 2021 AND Month = 4
			select @dysMay___ = Count(*) from @daysBetween where Year = 2021 AND Month = 5
			select @dysJun___ = Count(*) from @daysBetween where Year = 2021 AND Month = 6
			select @dysJul___ = Count(*) from @daysBetween where Year = 2021 AND Month = 7
			select @dysAug___ = Count(*) from @daysBetween where Year = 2021 AND Month = 8
			select @dysSep___ = Count(*) from @daysBetween where Year = 2021 AND Month = 9
			select @dysOct___ = Count(*) from @daysBetween where Year = 2021 AND Month = 10
			select @dysNov___ = Count(*) from @daysBetween where Year = 2021 AND Month = 11
			select @dysDec____ = Count(*) from @daysBetween where Year = 2021 AND Month = 12

			SELECT @dysJan22 = Count(*) from @daysBetween where Year = 2022 AND Month = 1
			SELECT @dysFeb22 = Count(*) from @daysBetween where Year = 2022 AND Month = 2
			SELECT @dysMar22 = Count(*) from @daysBetween where Year = 2022 AND Month = 3
			SELECT @dysApr22 = Count(*) from @daysBetween where Year = 2022 AND Month = 4
			SELECT @dysMay22 = Count(*) from @daysBetween where Year = 2022 AND Month = 5
			SELECT @dysJun22 = Count(*) from @daysBetween where Year = 2022 AND Month = 6
			SELECT @dysJul22 = Count(*) from @daysBetween where Year = 2022 AND Month = 7
			SELECT @dysAug22 = Count(*) from @daysBetween where Year = 2022 AND Month = 8
			SELECT @dysSep22 = Count(*) from @daysBetween where Year = 2022 AND Month = 9
			SELECT @dysOct22 = Count(*) from @daysBetween where Year = 2022 AND Month = 10
			SELECT @dysNov22 = Count(*) from @daysBetween where Year = 2022 AND Month = 11
			SELECT @dysDec22 = Count(*) from @daysBetween where Year = 2022 AND Month = 12 
			SELECT @dysJan23 = Count(*) from @daysBetween where Year = 2023 AND Month = 1
			SELECT @dysFeb23 = COUNT(*) FROM @daysBetween WHERE Year = 2023 AND Month = 2
			SELECT @dysMar23 = COUNT(*) FROM @daysBetween WHERE Year = 2023 AND Month = 3
			SELECT @dysApr23 = COUNT(*) FROM @daysBetween WHERE Year = 2023 AND Month = 4
			SELECT @dysMay23 = COUNT(*) FROM @daysBetween WHERE Year = 2023 AND Month = 5
			SELECT @dysJun23 = COUNT(*) FROM @daysBetween WHERE Year = 2023 AND Month = 6
			SELECT @dysJul23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 7
			SELECT @dysAug23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 8
			SELECT @dysSep23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 9
			SELECT @dysOct23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 10
			SELECT @dysNov23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 11
			SELECT @dysDec23 = COUNT(*) FROM @daysBetween WHERE YEAR = 2023 AND MONTH = 12
			SELECT @dysJan24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 1
			SELECT @dysFeb24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 2
			SELECT @dysMar24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 3 
			SELECT @dysApr24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 4
			SELECT @dysMay24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 5
			SELECT @dysJun24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 6
			SELECT @dysJul24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 7
			SELECT @dysAug24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 8
            SELECT @dysSep24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 9
			SELECT @dysOct24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 10
            SELECT @dysNov24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 11
            SELECT @dysDec24 = COUNT(*) FROM @daysBetween WHERE YEAR = 2024 AND MONTH = 12
            SELECT @dysJan25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 1
            SELECT @dysFeb25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 2
            SELECT @dysMar25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 3
            SELECT @dysApr25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 4
			SELECT @dysMAY25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 5
			SELECT @dysJUN25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 6
			SELECT @dysJUL25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 7
			SELECT @dysAUG25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 8
			select @dysSEP25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 9
			select @dysOCT25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 10
			select @dysNOV25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 11
			select @dysDEC25 = COUNT(*) FROM @daysBetween WHERE YEAR = 2025 AND MONTH = 12
			select @dysJAN26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 1
			select @dysFEB26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 2
			select @dysMAR26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 3
			select @dysAPR26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 4
			select @dysMAY26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 5
			select @dysJUN26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 6
			select @dysJUL26 = COUNT(*) FROM @daysBetween WHERE YEAR = 2026 AND MONTH = 7


			--if 'V85020011' = @SerialNumber select * from @daysBetween

			Declare @TotalStorageDays int
			SET  @TotalStorageDays =	@dysDec+
										@dysJan+
										@dysFeb+
										@dysMar+
										@dysApr+
										@dysMay+
										@dysJun+
										@dysJul+
										@dysAug+
										@dysSep+
										@dysOct+
										@dysNov+
										@dysDec_+
										@dysJan_+
										@dysFeb_+
										@dysMar_+
										@dysApr_+
										@dysMay_+
										@dysJun_+
										@dysJul_+
										@dysAug_+
										@dysSep_+
										@dysOct_+
										@dysNov_+
										@dysDec__+
										@dysJan__+
										@dysFeb__+
										@dysMar__+
										@dysApr__+
										@dysMay__+
										@dysJun__+
										@dysJul__+
										@dysAug__+
										@dysSep__+
										@dysOct__+
										@dysNov__+
										@dysDec___+
										@dysJan___+
										@dysFeb___+
										@dysMar___+
										@dysApr___+
										@dysMay___+
										@dysJun___+
										@dysJul___+
										@dysAug___+
										@dysSep___+
										@dysOct___+
										@dysNov___+
										@dysDec____+
										@dysJan22 +
										@dysFeb22 +
										@dysMar22 +
										@dysApr22 +
										@dysMay22 +
										@dysJun22 +
										@dysJul22 +
										@dysAug22 +
										@dysSep22 +
			                            @dysOct22 + 
										@dysNov22 + 
										@dysDec22 + 
										@dysJan23 + 
										@dysFeb23 + 
										@dysMar23 + 
										@dysApr23 + 
										@dysMay23 + 
										@dysJun23 +
										@dysJul23 +
										@dysAug23 + 
										@dysSep23 + 
										@dysOct23 + 
										@dysNov23 + 
										@dysDec23 + 
										@dysJan24 + 
										@dysFeb24 + 
										@dysMar24 + 
										@dysApr24 + 
										@dysMay24 + 
										@dysJun24 +
										@dysJul24 + 
										@dysAug24 +
                                        @dysSep24 +
										@dysOct24 +
                                        @dysNov24 +
                                        @dysDec24 +
                                        @dysJan25 +
                                        @dysFeb25 +
                                        @dysMar25 +
                                        @dysApr25 +
										@dysMAY25 +
										@dysJUN25 +
										@dysJUL25 +
										@dysAUG25 +
										@dysSEP25 +
										@dysOCT25 +
										@dysNOV25 +
										@dysDEC25 +
										@dysJAN26 +
										@dysFEB26 +
										@dysMAR26 +
										@dysAPR26 +
										@dysMAY26 +
										@dysJUN26 +
										@dysJUL26

			DECLARE @Grace int = 14;

			IF @partnerId in (551)
            BEGIN
                SELECT @Grace = 29
            END

			if(@dysJan_ >@Grace)
			begin
			 set @dysJan_ = @dysJan_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan_
			 SET @dysJan_ = 0
			end

			if(@dysFeb_ >@Grace)
			begin
			 set @dysFeb_ = @dysFeb_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb_
			 SET @dysFeb_ = 0
			end


			if(@dysMar_ >@Grace)
			begin
			 set @dysMar_ = @dysMar_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar_
			 SET @dysMar_ = 0
			end

			if(@dysApr_ >@Grace)
			begin
			 set @dysApr_ = @dysApr_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr_
			 SET @dysApr_ = 0
			end

			if(@dysMay_ >@Grace)
			begin
			 set @dysMay_ = @dysMay_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay_
			 SET @dysMay_ = 0
			end

			if(@dysJun_ >@Grace)
			begin
			 set @dysJun_ = @dysJun_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun_
			 SET @dysJun_ = 0
			end

			if(@dysJul_ >@Grace)
			begin
			 set @dysJul_ = @dysJul_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul_
			 SET @dysJul_ = 0
			end


			if(@dysAug_ >@Grace)
			begin
			 set @dysAug_ = @dysAug_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug_
			 SET @dysAug_ = 0
			end

			if(@dysSep_ >@Grace)
			begin
			 set @dysSep_ = @dysSep_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep_
			 SET @dysSep_ = 0
			end

			if(@dysOct_ >@Grace)
			begin
			 set @dysOct_ = @dysOct_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct_
			 SET @dysOct_ = 0
			end


			if(@dysNov_ >@Grace)
			begin
			 set @dysNov_ = @dysNov_ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNov_
			 SET @dysNov_ = 0
			end


			if(@dysDec__ >@Grace)
			begin
			 set @dysDec__ = @dysDec__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec__
			 SET @dysDec__ = 0
			end

			if(@dysJan__ >@Grace)
			begin
			 set @dysJan__ = @dysJan__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan__
			 SET @dysJan__ = 0
			end

			if(@dysFeb__ >@Grace)
			begin
			 set @dysFeb__ = @dysFeb__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb__
			 SET @dysFeb__ = 0
			end


			if(@dysMar__ >@Grace)
			begin
			 set @dysMar__ = @dysMar__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar__
			 SET @dysMar__ = 0
			end

			if(@dysApr__ >@Grace)
			begin
			 set @dysApr__ = @dysApr__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr__
			 SET @dysApr__ = 0
			END

			if(@dysMay__ >@Grace)
			begin
			 set @dysMay__ = @dysMay__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay__
			 SET @dysMay__ = 0
			end


			if(@dysJun__ >@Grace)
			begin
			 set @dysJun__ = @dysJun__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun__
			 SET @dysjun__ = 0
			END

			if(@dysJul__ >@Grace)
			begin
			 set @dysJul__ = @dysJul__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul__
			 SET @dysJul__ = 0
			END


			if(@dysAug__ >@Grace)
			begin
			 set @dysAug__ = @dysAug__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug__
			 SET @dysAug__ = 0
			END


			if(@dysSep__ >@Grace)
			begin
			 set @dysSep__ = @dysSep__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep__
			 SET @dysSep__ = 0
			END


			if(@dysOct__ >@Grace)
			begin
			 set @dysOct__ = @dysOct__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct__
			 SET @dysOct__ = 0
			END


			if(@dysNov__ >@Grace)
			begin
			 set @dysNov__ = @dysNov__ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNov__
			 SET @dysNov__ = 0
			END

			if(@dysDec___ >@Grace)
			begin
			 set @dysDec___ = @dysDec___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec___
			 SET @dysDec___ = 0
			END

			if(@dysJan___ >@Grace)
			begin
			 set @dysJan___ = @dysJan___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan___
			 SET @dysJan___ = 0
			END

			if(@dysFeb___ >@Grace)
			begin
			 set @dysFeb___ = @dysFeb___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb___
			 SET @dysFeb___ = 0
			END

			if(@dysMar___ >@Grace)
			begin
			 set @dysMar___ = @dysMar___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar___
			 SET @dysMar___ = 0
			END


			if(@dysApr___ >@Grace)
			begin
			 set @dysApr___ = @dysApr___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr___
			 SET @dysApr___ = 0
			END

			if(@dysMay___ >@Grace)
			begin
			 set @dysMay___ = @dysMay___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay___
			 SET @dysMay___ = 0
			END


			if(@dysJun___ >@Grace)
			begin
			 set @dysJun___ = @dysJun___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun___
			 SET @dysJun___ = 0
			END


			if(@dysJul___ >@Grace)
			begin
			 set @dysJul___ = @dysJul___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul___
			 SET @dysJul___ = 0
			END

			if(@dysAug___ >@Grace)
			begin
			 set @dysAug___ = @dysAug___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug___
			 SET @dysAug___ = 0
			END

			if(@dysSep___ >@Grace)
			begin
			 set @dysSep___ = @dysSep___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep___
			 SET @dysSep___ = 0
			END

			if(@dysOct___ >@Grace)
			begin
			 set @dysOct___ = @dysOct___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct___
			 SET @dysOct___ = 0
			END

			if(@dysNov___ >@Grace)
			begin
			 set @dysNov___ = @dysNov___ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct___
			 SET @dysNov___ = 0
			END

			if(@dysDec____ >@Grace)
			begin
			 set @dysDec____ = @dysDec____ - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec____
			 SET @dysDec____ = 0
			END

			--@dysJan22
			if(@dysJan22 >@Grace)
			begin
			 set @dysJan22 = @dysJan22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan22
			 SET @dysJan22 = 0
			END

			if(@dysFeb22 >@Grace)
			begin
			 set @dysFeb22 = @dysFeb22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb22
			 SET @dysFeb22 = 0
			END

			--@dysMar22
			if(@dysMar22 >@Grace)
			begin
			 set @dysMar22 = @dysMar22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar22
			 SET @dysMar22 = 0
			END

			if(@dysApr22 >@Grace)
			begin
			 set @dysApr22 = @dysApr22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr22
			 SET @dysApr22 = 0
			END

			if(@dysMay22 >@Grace)
			begin
			 set @dysMay22 = @dysMay22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay22
			 SET @dysMay22 = 0
			END

			if(@dysJun22 >@Grace)
			begin
			 set @dysJun22 = @dysJun22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun22
			 SET @dysJun22 = 0
			END

			--@dysJul22
			if(@dysJul22 >@Grace)
			begin
			 set @dysJul22 = @dysJul22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul22
			 SET @dysJul22 = 0
			END

			if(@dysAug22 >@Grace)
			begin
			 set @dysAug22 = @dysAug22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug22
			 SET @dysAug22 = 0
			END

			if(@dysSep22 >@Grace)
			begin
			 set @dysSep22 = @dysSep22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep22
			 SET @dysSep22 = 0
			END

			if(@dysOct22 >@Grace)
			begin
			 set @dysOct22 = @dysOct22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct22
			 SET @dysOct22 = 0
			END

			if(@dysNov22 >@Grace)
			begin
			 set @dysNov22 = @dysNov22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNov22
			 SET @dysNov22 = 0
			END

			if(@dysDec22 >@Grace)
			begin
			 set @dysDec22 = @dysDec22 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec22
			 SET @dysDec22 = 0
			END

			if(@dysJan23 >@Grace)
			begin
			 set @dysJan23 = @dysJan23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan23
			 SET @dysJan23 = 0
			END 

			if(@dysFeb23 >@Grace)
			begin
			 set @dysFeb23 = @dysFeb23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb23
			 SET @dysFeb23 = 0
			END

			if(@dysMar23 >@Grace)
			begin
			 set @dysMar23 = @dysMar23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar23
			 SET @dysMar23 = 0
			END

			if(@dysApr23 >@Grace)
			begin
			 set @dysApr23 = @dysApr23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr23
			 SET @dysApr23 = 0
			END

			if(@dysMay23 >@Grace)
			begin
			 set @dysMay23 = @dysMay23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay23
			 SET @dysMay23 = 0
			END

			if(@dysJun23 >@Grace)
			begin
			 set @dysJun23 = @dysJun23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun23
			 SET @dysJun23 = 0
			END 

			if(@dysJul23 >@Grace)
			begin
			 set @dysJul23 = @dysJul23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul23
			 SET @dysJul23 = 0
			END--

			if(@dysAug23 >@Grace)
			begin
			 set @dysAug23 = @dysAug23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug23
			 SET @dysAug23 = 0
			END

			if(@dysSep23 >@Grace)
			begin
			 set @dysSep23 = @dysSep23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep23
			 SET @dysSep23 = 0
			END

			if(@dysOct23 >@Grace)
			begin
			 set @dysOct23 = @dysOct23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct23
			 SET @dysOct23 = 0
			END

			if(@dysNov23 >@Grace)
			begin
			 set @dysNov23 = @dysNov23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNov23
			 SET @dysNov23 = 0
			END

			if(@dysDec23 >@Grace)
			begin
			 set @dysDec23 = @dysDec23 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec23
			 SET @dysDec23 = 0
			END

			if(@dysJan24 >@Grace)
			begin
			 set @dysJan24 = @dysJan24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan24
			 SET @dysJan24 = 0
			END

			if(@dysFeb24 >@Grace)
			begin
			 set @dysFeb24 = @dysFeb24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb24
			 SET @dysFeb24 = 0
			END

			if(@dysMar24 >@Grace)
			begin
			 set @dysMar24 = @dysMar24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar24
			 SET @dysMar24 = 0
			END

			if(@dysApr24 >@Grace)
			begin
			 set @dysApr24 = @dysApr24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr24
			 SET @dysApr24 = 0
			END 


			if(@dysMay24 >@Grace)
			begin
			 set @dysMay24 = @dysMay24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMay24
			 SET @dysMay24 = 0
			END

			if(@dysJun24 >@Grace)
			begin
			 set @dysJun24 = @dysJun24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJun24
			 SET @dysJun24 = 0
			END

			if(@dysJul24 >@Grace)
			begin
			 set @dysJul24 = @dysJul24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJul24
			 SET @dysJul24 = 0
			END--@dysAug24

			if(@dysAug24 >@Grace)
			begin
			 set @dysAug24 = @dysAug24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAug24
			 SET @dysAug24 = 0
			END

            if(@dysSep24 >@Grace)
			begin
			 set @dysSep24 = @dysSep24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSep24
			 SET @dysSep24 = 0
			END

			if(@dysOct24 >@Grace)
			begin
			 set @dysOct24 = @dysOct24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOct24
			 SET @dysOct24 = 0
			END

            if(@dysNov24 >@Grace)
			begin
			 set @dysNov24 = @dysNov24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNov24
			 SET @dysNov24 = 0
			END

            if(@dysDec24 >@Grace)
			begin
			 set @dysDec24 = @dysDec24 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDec24
			 SET @dysDec24 = 0
			END

            if(@dysJan25 >@Grace)
			begin
			 set @dysJan25 = @dysJan25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJan25
			 SET @dysJan25 = 0
			END

            if(@dysFeb25 >@Grace)
			begin
			 set @dysFeb25 = @dysFeb25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFeb25
			 SET @dysFeb25 = 0
			END

            if(@dysMar25 >@Grace)
			begin
			 set @dysMar25 = @dysMar25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMar25
			 SET @dysMar25 = 0
			END

            if(@dysApr25 >@Grace)
			begin
			 set @dysApr25 = @dysApr25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysApr25
			 SET @dysApr25 = 0
			END

			if(@dysMAY25 > @Grace)
			begin
			 set @dysMAY25 = @dysMAY25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMAY25
			 SET @dysMAY25 = 0
			END

			if(@dysJUN25 > @Grace)
			begin
			 set @dysJUN25 = @dysJUN25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJUN25
			 SET @dysJUN25 = 0
			END

			
			if(@dysJUL25 > @Grace)
			begin
			 set @dysJUL25 = @dysJUL25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJUL25
			 SET @dysJUL25 = 0
			END

			if(@dysAUG25 > @Grace)
			begin
			 set @dysAUG25 = @dysAUG25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAUG25
			 SET @dysAUG25 = 0
			END

			if(@dysSEP25 > @Grace)
			begin
			 set @dysSEP25 = @dysSEP25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysSEP25
			 SET @dysSEP25 = 0
			END


			if(@dysOCT25 > @Grace)
			begin
			 set @dysOCT25 = @dysOCT25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysOCT25
			 SET @dysOCT25 = 0
			END

			if(@dysNOV25 > @Grace)
			begin
			 set @dysNOV25 = @dysNOV25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysNOV25
			 SET @dysNOV25 = 0
			END

			if(@dysDEC25 > @Grace)
			begin
			 set @dysDEC25 = @dysDEC25 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysDEC25
			 SET @dysDEC25 = 0
			END
			
			if(@dysJAN26 > @Grace)
			begin
			 set @dysJAN26 = @dysJAN26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJAN26
			 SET @dysJAN26 = 0
			END

			if(@dysFEB26 > @Grace)
			begin
			 set @dysFEB26 = @dysFEB26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysFEB26
			 SET @dysFEB26 = 0
			END

			if(@dysMAR26 > @Grace)
			begin
			 set @dysMAR26 = @dysMAR26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMAR26
			 SET @dysMAR26 = 0
			END
			
			if(@dysAPR26 > @Grace)
			begin
			 set @dysAPR26 = @dysAPR26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysAPR26
			 SET @dysAPR26 = 0
			END
			
			if(@dysMAY26 > @Grace)
			begin
			 set @dysMAY26 = @dysMAY26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysMAY26
			 SET @dysMAY26 = 0
			END
			
			if(@dysJUN26 > @Grace)
			begin
			 set @dysJUN26 = @dysJUN26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJUN26
			 SET @dysJUN26 = 0
			END
			
			
			if(@dysJUL26 > @Grace)
			begin
			 set @dysJUL26 = @dysJUL26 - @Grace
			 set @Grace = 0;
			end
			else
			begin
			 SET @Grace = @Grace - @dysJUL26
			 SET @dysJUL26 = 0
			END
			
			--GET DELIVERY SP CODE
			declare @DeliverySP nvarchar(50)
			SET @DeliverySP = null

			if @PRO is not null
			BEGIN
				SELECT
					@DeliverySP =[ServiceProviderID],
					@ServiceLevel = ServiceLevel
				  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_Orders]
				  WHERE PartnerPrimaryOrderID =  @PRO
				  AND JobType = 'DELIVERY'
			END

			UPDATE @gridResult
			Set Dec = @dysDec, Jan = @dysJan, Feb = @dysFeb, Mar = @dysMar,  Apr = @dysApr, May = @dysMay ,
			Jun = @dysJun , Jul = @dysJul,  Aug = @dysAug, Sep = @dysSep, Oct = @dysOct,Nov = @dysNov,
			Dec_ =@dysDec_, Jan_ =@dysJan_, Feb_ =@dysFeb_, Mar_ = @dysMar_, Apr_=@dysApr_, May_ = @dysMay_,
			Jun_ = @dysJun_, Jul_ = @dysJul_,Aug_ = @dysAug_, Sep_ = @dysSep_,Oct_=@dysOct_,Nov_=@dysNov_,Dec__ =@dysDec__,Jan__ =@dysJan__,
			Feb__ =@dysFeb__,
			Mar__ =@dysMar__,Apr__ =@dysApr__,May__ =@dysMay__,Jun__ =@dysJun__,Jul__ =@dysJul__,Aug__ =@dysAug__,Sep__ =@dysSep__,Oct__ =@dysOct__,
			Nov__ =@dysNov__, Dec___ =@dysDec___, Jan___ =@dysJan___,Feb___ =@dysFeb___,Mar___ =@dysMar___,Apr___ =@dysApr___,May___ =@dysMay___,
			Jun___ =@dysJun___,Jul___ =@dysJul___,Aug___ =@dysAug___,Sep___ =@dysSep___,Oct___ =@dysOct___,Nov___ =@dysNov___,
			Dec____ =@dysDec____,
			Jan22 = @dysJan22,
			Feb22 = @dysFeb22,
			Mar22 = @dysMar22,
			Apr22 = @dysApr22,
			May22 = @dysMay22,
			Jun22 = @dysJun22,
			Jul22 = @dysJul22,
			Aug22 = @dysAug22,
			Sep22 = @dysSep22,
			Oct22 = @dysOct22,
			Nov22 = @dysNov22,
			Dec22 = @dysDec22,
			Jan23 = @dysJan23,
			Feb23 = @dysFeb23,
			Mar23 = @dysMar23,
			Apr23 = @dysApr23,
			May23 = @dysMay23,
			Jun23 = @dysJun23,
			Jul23 = @dysJul23,
			Aug23 = @dysAug23,
			Sep23 = @dysSep23,
			Oct23 = @dysOct23,
			Nov23 = @dysNov23,
			Dec23 = @dysDec23,
			Jan24 = @dysJan24,
			Feb24 = @dysFeb24,
			Mar24 = @dysMar24,
			Apr24 = @dysApr24,
			May24 = @dysMay24,
			Jun24 = @dysJun24,
			Jul24 = @dysJul24,
			Aug24 = @dysAug24,
            Sep24 = @dysSep24,
			Oct24 = @dysOct24,
            Nov24 = @dysNov24,
            Dec24 = @dysDec24,
            Jan25 = @dysJan25,
            Feb25 = @dysFeb25,
            Mar25 = @dysMar25,
            Apr25 = @dysApr25,
			may25 = @dysMAY25,
			JUN25 = @dysJUN25,
			JUL25 = @dysJUL25,
			AUG25 = @dysAUG25,
			SEP25 = @dysSEP25,
			OCT25 = @dysOCT25,
			NOV25 = @dysNOV25,
			DEC25 = @dysDEC25,
			JAN26 = @dysJAN26,
			FEB26 = @dysFEB26,
			MAR26 = @dysMAR26,
			APR26 = @dysAPR26,
			MAY26 = @dysMAY26,
			JUN26 = @dysJUN26,
			JUL26 = @dysJUL26,
			TotalStorageDys = @TotalStorageDays,
			spdelivery = @DeliverySP, servicelevel = @ServiceLevel
			WHERE PK = @pk

			Set @dysDec = 0
			Set @dysJan = 0
			Set @dysFeb = 0
			Set @dysMar = 0
			Set @dysApr = 0
			Set @dysMay = 0
			Set @dysJun = 0
			Set @dysJul = 0
			Set @dysAug = 0
			Set @dysSep = 0
			Set @dysOct = 0
			Set @dysNov = 0
			Set @dysDec_ = 0
			Set @dysJan_ = 0
			Set @dysFeb_ = 0
			Set @dysMar_ = 0
			Set @dysApr_ = 0
			Set @dysMay_ = 0
			Set @dysJun_ = 0
			Set @dysJul_ = 0
			Set @dysAug_ = 0
			Set @dysSep_ = 0
			Set @dysOct_ = 0
			Set @dysNov_ = 0
			Set @dysDec__ = 0
			Set @dysJan__ = 0
			Set @dysFeb__ = 0
			Set @dysMar__ = 0
			Set @dysApr__ = 0
			Set @dysMay__ = 0
			Set @dysJun__ = 0
			Set @dysJul__ = 0
			Set @dysAug__ = 0
			Set @dysSep__ = 0
			Set @dysOct__ = 0
			Set @dysNov__ = 0
			Set @dysDec___ = 0
			Set @dysJan___ = 0
			Set @dysFeb___ = 0
			Set @dysMar___ = 0
			Set @dysApr___ = 0
			Set @dysMay___ = 0
			Set @dysJun___ = 0
			Set @dysJul___ = 0
			Set @dysAug___ = 0
			Set @dysSep___ = 0
			Set @dysOct___ = 0
			Set @dysNov___ = 0
			SET @dysDec____ = 0
			SET @dysJan22 = 0
			SET @dysFeb22 = 0
			SET @dysMar22 = 0
			SET @dysApr22 = 0
			SET @dysMay22 = 0
			SET @dysJun22 = 0
			SET @dysJul22 = 0
			SET @dysAug22 = 0
			SET @dysSep22 = 0
			SET @dysOct22 = 0
			SET @dysNov22 = 0
			SET @dysDec22 = 0
			SET @dysJan23 = 0
			SET @dysFeb23 = 0
			SET @dysMar23 = 0
			SET @dysApr23 = 0
			SET @dysMay23 = 0
			SET @dysJun23 = 0
			SET @dysJul23 = 0
			SET @dysAug23 = 0
			SET @dysSep23 = 0
			SET @dysOct23 = 0
			SET @dysNov23 = 0
			SET @dysDec23 = 0
			SET @dysJan24 = 0
			SET @dysFeb24 = 0
			SET @dysMar24 = 0
			SET @dysApr24 = 0
			SET @dysMay24 = 0
			SET @dysJun24 = 0
			SET @dysJul24 = 0
			SET @dysAug24 = 0
            SET @dysSep24 = 0
			SET @dysOct24 = 0
            SET @dysNov24 = 0
            SET @dysDec24 = 0
            SET @dysJan25 = 0
            SET @dysFeb25 = 0
            SET @dysMar25 = 0
            SET @dysApr25 = 0
			SET @dysMAY25 = 0
			SET @dysJUN25 = 0
			set @dysJUL25 = 0
			SET @dysAUG25 = 0
			SET @dysSEP25 = 0
			set @dysOCT25 = 0
			set @dysNOV25 = 0
			set @dysDEC25 = 0
			set @dysJAN26 = 0
			set @dysFEB26 = 0
			set @dysMAR26 = 0
			set @dysAPR26 = 0
			set @dysMAY26 = 0
			set @dysJUN26 = 0
			set @dysJUL26 = 0

			set @ServiceLevel = ''
			DELETE FROM @daysBetween

			SELECT @pk = @pk + 1
		END

		Select
		xyear,
		xmonth,
		serialnumber,
		pro,
		servicelevel,
		spdelivery,
		SKU,CONVERT(date, StartDate) StartDate,
		CONVERT(date, ShippedDate) ShipDate,
		Dec,
		Jan,
		Feb,
		Mar,
		Apr,
		May,
		Jun,
		Jul,
		Aug,
		Sep,
		Oct,
		Nov,
		Dec_,
		Jan_,
		Feb_,
		Mar_,
		Apr_,
		May_,
		Jun_,
		Jul_,
		Aug_,
		Sep_,
		Oct_,
		Nov_,
		Dec__,
		Jan__,
		Feb__,
		Mar__,
		Apr__,
		May__,
		Jun__,
		Jul__,
		Aug__,
		Sep__,
		Oct__,
		Nov__,
		Dec___,
		Jan___,
		Feb___,
		Mar___,
		Apr___,
		May___,
		Jun___,
		Jul___,
		Aug___,
		Sep___,
		Oct___,
		Nov___,
		Dec____,
		Jan22,
		Feb22,
		Mar22,
		Apr22,
		May22,
		Jun22,
		Jul22,
		Aug22,
		Sep22,
		Oct22,
		Nov22,
		Dec22,
		Jan23,
		Feb23,
		Mar23,
		Apr23,
		May23,
		Jun23,
		Jul23,
		Aug23,
		Sep23,
		Oct23,
		Nov23,
		Dec23,
		Jan24,
		Feb24,
		Mar24,
		Apr24,
		May24,
		Jun24,
		Jul24,
		Aug24,
        Sep24,
		Oct24,
        Nov24,
        Dec24,
        Jan25,
        Feb25,
        Mar25,
        Apr25,
		MAY25,
		JUN25,
		JUL25,
		AUG25,
		sep25,
		OCT25,
		NOV25,
		dec25,
		jan26,
		feb26,
		mar26,
		apr26,
		MAY26,
		JUN26,
		JUL26,
		--iif( Dec + Jan + Feb+ Mar >= 14,  Dec + Jan + Feb+ Mar , 0 ) BillableDays,
		(
		Dec + Jan + Feb+ Mar+ Apr + May + Jun + Jul+ Aug+ Sep+ Oct + Nov + Dec_ + Jan_+ Feb_ + Mar_+ Apr_ + May_
		+ Jun_ + Jul_ + Aug_ + Sep_+ Oct_+Nov_+Dec__+Jan__ +Feb__+Mar__+Apr__+May__ +Jun__ +Jul__+Aug__ +Sep__+Oct__ +Nov__
		+Dec___+Jan___ +Feb___+Mar___+Apr___+May___+Jun___+Jul___+Aug___+Sep___+Oct___+Nov___
		+ Dec____
		+ Jan22
		+ Feb22
		+ Mar22
		+ Apr22
		+ May22
		+ Jun22
		+ Jul22
		+ Aug22
		+ Sep22
        + Oct22
		+ Nov22
		+ Dec22
		+ Jan23
		+ Feb23
		+ Mar23
		+ Apr23
		+ May23
		+ Jun23
		+ Jul23
		+ Aug23
		+ Sep23
		+ Oct23
		+ Nov23
		+ Dec23
		+ Jan24
		+ Feb24
		+ Mar24
		+ Apr24
		+ May24
		+ Jun24
		+ Jul24
		+ Aug24
        + Sep24
		+ Oct24
        + Nov24
        + Dec24
        + Jan25
        + Feb25
        + Mar25
        + Apr25
		+ may25
		+ JUN25
		+ JUL25
		+ AUG25
		+ sep25
		+ OCT25
		+ NOV25
		+ DEC25
		+ JAN26
		+ FEB26
		+ MAR26
		+ APR26
		+ MAY26
		+ JUN26
		+ JUL26
		) BillableDays,
		TotalStorageDys
		from @gridResult
END
GO


