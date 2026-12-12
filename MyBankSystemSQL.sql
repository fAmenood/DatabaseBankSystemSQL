CREATE DATABASE BankSystemSQL;

USE BankSystemSQL;

CREATE TABLE Cities
(
	IdCity Int PRIMARY KEY IDENTITY(1,1),
	NameCity NVARCHAR(50) NOT NULL

);
INSERT INTO Cities(NameCity) VALUES (N'Минск'), (N'Могилев'), (N'Витебск'),(N'Гродно'),(N'Гомель'),(N'Брест');



CREATE TABLE Banks
(
	IdBank INT PRIMARY KEY IDENTITY(1,1),
	NameBank NVARCHAR(50) NOT NULL
);

INSERT INTO Banks(NameBank) Values ('Беларусбанк'),('Альфа-банк'),('Сбер банк'),('Банк ВТБ'),('ПаритетБанк'),('БСБ Банк');




CREATE TABLE Branches
(
	IdBranch INT PRIMARY KEY IDENTITY(1,1),
	IdCity INT NOT NULL,
	IdBank INT NOT NULL,
	BranchAddress NVARCHAR(50) NOT NULL,
	FOREIGN KEY (IdBank) REFERENCES dbo.Banks(IdBank),
	FOREIGN KEY (IdCity) REFERENCES dbo.Cities(IdCity)
);

INSERT INTO Branches(IdCity,IdBank,BranchAddress) VALUES
(1,2,N'ул.Советская, 56'),
(1,3,N'ул Ленина, 136'),
(2,2,N'проспект Независимости, 78'),
(5,4,N'ул Светлое, 12'),
(3,5,N'ул Непокоренных, 45');



CREATE TABLE StatusDescription
(
	IdDescription INT PRIMARY KEY IDENTITY(1,1),
	DescriptionName NVARCHAR(50) NOT NULL
);

INSERT INTO StatusDescription(DescriptionName) VALUES (N'Инвалид'),(N'Безработный'),(N'Студент'),(N'Пенсионер'),(N'Самозанятый'),(N'Работник')



CREATE TABLE SocialStatuses
(
	IdStatus INT PRIMARY KEY IDENTITY(1,1),
	IdDescription INT NOT NULL,
	CONSTRAINT FK_SocialStatuses_StatusDescription FOREIGN KEY (IdDescription) REFERENCES StatusDescription(IdDescription)
);

INSERT INTO SocialStatuses(IdDescription) VALUES (1),(2),(3),(4),(5),(6);




CREATE TABLE Clients
(
	IdClient INT PRIMARY KEY IDENTITY(1,1),
	FirstName NVARCHAR(20) NOT NULL,
	LastName NVARCHAR(20) NOT NULL,
	PhoneNumber NVARCHAR(50) NOT NULL,
	Email NVARCHAR(100),
	IdStatus INT NOT NULL,
	CONSTRAINT FK_Clients_SocialStatuses FOREIGN KEY (IdStatus) REFERENCES SocialStatuses(IdStatus)
);


INSERT INTO Clients(FirstName,LastName,PhoneNumber,Email,IdStatus) VALUES 
(N'Иван',N'Иванов','+375291623456',N'ivanov@yandex.ru',2),
(N'Дмитрий',N'Александров','+375441185819',N'dmitrii@mail.ru',3),
(N'Александр',N'Николаев','+375291944758',N'alexxela@gmail.com',3),
(N'Антонина','NСтрельцова','+375254756437',N'antonina2001@gmail.com',3),
(N'Наталья',N'Полосова','+375221141768',N'natalia@mail.ru',6),
(N'Петр',N'Петров','+375441754673',N'petrovpetr@mail.ru',6);



CREATE TABLE Accounts
(
	IdAccount INT PRIMARY KEY IDENTITY(1,1),
	IdClient INT NOT NULL,
	IdBank INT NOT NULL,
	Balance DECIMAL(15,2) DEFAULT 0
	FOREIGN KEY (IdClient) REFERENCES Clients(IdClient),
	FOREIGN KEY (IdBank) REFERENCES Banks(IdBank),
	CONSTRAINT UQ_Client_Bank UNIQUE (IdClient,IdBank)
);
ALTER TABLE Accounts WITH NOCHECK
	ADD CHECK (Balance>=0);

INSERT INTO Accounts(IdClient,IdBank,Balance) VALUES
(1,1,1250),
(1,2,1500),
(2,3,750),
(3,1,1500),
(5,4,843),
(6,5,256);




CREATE TABLE Cards
(
	IdCard INT PRIMARY KEY IDENTITY(1,1),
	IdAccount INT NOT NULL,
	NumberCard VARCHAR(20) NOT NULL UNIQUE,
	Balance Decimal(15,2) DEFAULT 0,
    FOREIGN KEY (IdAccount) REFERENCES Accounts(IdAccount)
);

INSERT INTO Cards(IdAccount,NumberCard,Balance) VALUES
(1,'5747171747391452',500),
(1,'7561905637185261',750),
(3,'3315767281932531',600),
(5,'1185272958282599',443),
(4,'8875726185750182',1100);


SELECT DISTINCT bank.NameBank FROM Banks bank
JOIN Branches br On bank.IdBank=br.IdBank
JOIN Cities c On c.IdCity =br.IdCity
WHERE c.NameCity= N'Минск';


SELECT cli.FirstName +' ' + cli.LastName as NameClient,
	car.NumberCard, car.Balance,
	bank.NameBank
FROM Cards car
JOIN Accounts acc ON car.IdAccount = acc.IdAccount
Join Banks bank ON acc.IdBank= bank.IdBank
Join Clients cli ON acc.IdClient=cli.IdClient


	
SELECT acc.IdAccount,acc.Balance,
 ISNULL(SUM(car.Balance),0) AS AllCardsBalance,
 acc.Balance - ISNULL(SUM(car.Balance),0) as diff
FROM Accounts acc
LEFT JOIN Cards car ON acc.IdAccount = car.IdAccount
GROUP BY acc.IdAccount, acc.Balance
HAVING acc.Balance <> ISNULL(SUM(car.Balance),0);


SELECT sd.DescriptionName, COUNT(car.IdCard) AS Amount
FROM StatusDescription sd
JOIN SocialStatuses ss ON sd.IdDescription= ss.IdDescription
JOIN Clients cli ON cli.IdStatus=ss.IdStatus
JOIN Accounts acc ON cli.IdClient=acc.IdClient
JOIN Cards car ON acc.IdAccount=car.IdAccount
GROUP BY sd.DescriptionName;


SELECT sd.DescriptionName,
(
	SELECT COUNT(*) FROM Clients cli 
	JOIN Accounts acc ON cli.IdClient = acc.IdClient
	JOIN Cards car ON acc.IdAccount = car.IdAccount
	WHERE cli.IdStatus = ss.IdStatus
) AS Amount

FROM StatusDescription sd
JOIN SocialStatuses ss ON sd.IdDescription =ss.IdDescription



GO
CREATE PROCEDURE AddMoneyForSocialStatus
	@IdStatus INT 
AS
BEGIN



	BEGIN TRY
		BEGIN TRANSACTION;
		IF NOT EXISTS(SELECT 1 FROM SocialStatuses WHERe IdStatus= @IdStatus)
		BEGIN
			ROLLBACK TRANSACTION;
			THROW 50000,'Invalid id',1;

		END;
	
		IF NOT EXISTS
		(
			SELECT 1 FROM Accounts acc
			JOIN Clients cli ON acc.IdClient=cli.IdClient
			WHERE cli.IdStatus = @IdStatus
		)

		BEGIN
			ROLLBACK TRANSACTION;
			THROW 50001,'Does not have accounts for this status',1;
		END;

		UPDATE acc
		SET acc.Balance +=10
		FROM Accounts acc
		JOIN Clients cli ON acc.IdClient= cli.IdClient
		WHERE cli.IdStatus= @IdStatus;

		COMMIT TRANSACTION;
		PRINT 'Ten dollars successfully added';
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT>0
			ROLLBACK TRANSACTION;


		PRINT 'Error ' + ERROR_MESSAGE();
		THROW;
	END CATCH
END;
GO

EXEC AddMoneyForSocialStatus @IdStatus = 10;

DECLARE @IdStatusWithoutAccounts INT;
SELECT TOP 1 @IdStatusWithoutAccounts=IdStatus
FROM SocialStatuses
WHERE IdStatus NOT IN
(
	SELECT DISTINCT IdStatus FROM Clients
	WHERE IdClient IN (SELECT IdClient FROM Accounts)
);

IF @IdStatusWithoutAccounts IS NOT NULL
BEGIN
	EXEC AddMoneyForSocialStatus @IdStatus= @IdStatusWithoutAccounts;
END;
ELSE
BEGIN
	PRINT 'Statuses have at least one account';
END

BEGIN
	DECLARE @IdStatusRight INT =2;


	SELECT a.IdAccount,a.Balance AS BalanceBeforeMoney, cli.IdStatus FROM Accounts a
	JOIN Clients cli ON cli.IdClient=a.IdClient
	WHERE cli.IdStatus =@IdStatusRight;

	EXEC AddMoneyForSocialStatus @IdStatus =@IdStatusRight;

	SELECT a.IdAccount,a.Balance AS BalanceAfterMoney, cli.IdStatus FROM Accounts a
	JOIN Clients cli ON cli.IdClient=a.IdClient
	WHERE cli.IdStatus =@IdStatusRight;
END


SELECT cli.FirstName + ' ' +cli.LastName AS FullName,
	acc.Balance,
	ISNULL(SUM(car.Balance),0) AS CardBalance,
	acc.Balance - ISNULL(SUM(car.Balance),0) AS AvailableBalance 

FROM Clients cli
JOIN Accounts acc ON cli.IdClient=acc.IdClient
JOIN Cards car ON acc.IdAccount=car.IdAccount
GROUP BY cli.FirstName,cli.LastName,acc.Balance;



GO 
CREATE OR ALTER PROCEDURE AddMoneyFromAccountToCard
	@IdCard INT,
	@Amount DECIMAL(15,2)
AS 
BEGIN	
	DECLARE @IdAccount INT;
	DECLARE @AccountBalance DECIMAL(15,2);
	DECLARE @CardBalance DECIMAL(15,2);
	DECLARE @AvailableBalance Decimal(15,2);

	BEGIN TRY
		BEGIN TRANSACTION;

			SELECT @IdAccount=IdAccount FROM Cards WHERE IdCard=@IdCard;
			IF @IdAccount IS NULL
			BEGIN 
				ROLLBACK;
				THROW 50000, 'Card not found', 1;
			END;

			SELECT @AccountBalance= Balance FROM Accounts
			WHERE IdAccount= @IdAccount;

			SELECT @CardBalance = ISNULL(SUM(Balance),0) FROM Cards
			WHERE IdAccount = @IdAccount;

			SET @AvailableBalance = @AccountBalance-@CardBalance;

			if @AvailableBalance<@Amount
			BEGIN 
				ROLLBACK;
				THROW 50001,
				'Not enough money ',1;				
			END;
			
			UPDATE Cards SET Balance += @Amount
			WHERE IdCard =@IdCard;

			COMMIT TRANSACTION;

			PRINT 'Successfully transfered ' + CONVERT(VARCHAR(20),@Amount) + ' to card ' + CONVERT(VARCHAR(20),@IdCard);

	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT >0
			ROLLBACK;

		PRINT 'Error in tranfering funds: ' + ERROR_MESSAGE();
		THROW;
	END CATCH;
END;
GO

SELECT * FROM Cards WHERE IdCard=4;
EXEC AddMoneyFromAccountToCard @IdCard = 4,@Amount =10;
SELECT * FROM Cards WHERE IdCard =4;



GO
CREATE OR ALTER TRIGGER AccountBalanceTrigger ON Accounts AFTER UPDATE,INSERT 
AS
BEGIN 
	IF UPDATE(Balance)
	BEGIN
		IF EXISTS
		(
			SELECT ins.IdAccount
			FROM inserted ins
			LEFT JOIN
			(
				SELECT IdAccount,SUM(Balance) AS CardBalance
				FROM Cards
				GROUP BY IdAccount
			) car ON ins.IdAccount= car.IdAccount
			WHERE ins.Balance< ISNULL(car.CardBalance,0)
		)
		BEGIN
			ROLLBACK;
			THROW 50000,'The account balance cannot be less than the amount of the card balance',1;
		END
	END
END;

GO
CREATE OR ALTER TRIGGER CardBalanceTrigger ON CARDS AFTER UPDATE,INSERT
AS 
BEGIN
	IF EXISTS
	(
		SELECT acc.IdAccount 
		FROM Accounts acc
		JOIN
		(
			SELECT IdAccount,SUM(Balance) AS CardBalance 
			FROM Cards
			GROUP BY IdAccount
		)car ON acc.IdAccount= car.IdAccount
		WHERE acc.Balance = car.CardBalance
	)
	BEGIN
		ROLLBACK;
		THROW 50001, 'The amount of card balances cannot exceed the account balance',1;
	END;
END;
GO



BEGIN TRY
	UPDATE Accounts
	SET Balance=1240
	WHERE IdAccount=1
END TRY 
BEGIN CATCH
	PRINT 'Error: ' + ERROR_MESSAGE();
END CATCH

BEGIN TRY
	UPDATE Cards
	SET Balance=900
	WHERE IdCard=4

	UPDATE Cards
	SET Balance=600
	WHERE IdCard=2
END TRY
BEGIN CATCH
	PRINT 'Error: ' + ERROR_MESSAGE()
END CATCH

SELECT * FROM Accounts WHERE IdAccount = 1 
select * from Cards WHERE IdCard IN (2,4);
