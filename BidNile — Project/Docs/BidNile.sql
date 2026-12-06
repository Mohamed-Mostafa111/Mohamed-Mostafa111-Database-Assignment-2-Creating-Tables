-- ==========================================
-- Task 2 — CREATE
-- ==========================================
CREATE DATABASE BidNile;
GO

USE BidNile;
GO

CREATE SCHEMA [Identity];
GO
CREATE SCHEMA [Logistics];
GO
CREATE SCHEMA [Catalog];
GO
CREATE SCHEMA [Bidding];
GO

CREATE TABLE [Identity].Members
(
    ID                     UNIQUEIDENTIFIER NOT NULL CONSTRAINT DF_Identity_Members_MemberId DEFAULT NEWSEQUENTIALID(),
    FullName               NVARCHAR(100)    NOT NULL,
    Email                  VARCHAR(254)     NOT NULL,
    PhoneNumber            VARCHAR(16)      NOT NULL,
    National_ID            VARCHAR(20)      NOT NULL,
    BirthDate              DATE             NOT NULL,
    IS_Verfied             BIT              NOT NULL CONSTRAINT DF_Identity_Members_IsVerified DEFAULT 0,
    Registered_At          DATETIME2(3)     NOT NULL CONSTRAINT DF_Identity_Members_RegisteredAt DEFAULT SYSUTCDATETIME(),
    City_ID                INT              NOT NULL,
    Invited_By_Member_ID   UNIQUEIDENTIFIER NULL,
    Works_In_Warehouse_ID  INT              NULL,

    CONSTRAINT PK_Identity_Members PRIMARY KEY (ID),
    CONSTRAINT CK_Identity_Members_FullName_NotBlank CHECK (LEN(LTRIM(RTRIM(FullName))) > 0),
    CONSTRAINT UQ_Identity_Members_Email UNIQUE (Email),
    CONSTRAINT CK_Identity_Members_Email_Format CHECK (Email LIKE '%_@_%._%' AND Email NOT LIKE '% %'),
    CONSTRAINT CK_Identity_Members_Phone_Intl CHECK (PhoneNumber LIKE '+[1-9]%'),
    CONSTRAINT UQ_Identity_Members_NationalId UNIQUE (National_ID),
    CONSTRAINT CK_Identity_Members_Age18 CHECK (DATEADD(YEAR, 18, BirthDate) <= CAST(Registered_At AS DATE)),
    CONSTRAINT CK_Identity_Members_NoSelfInvite CHECK (Invited_By_Member_ID IS NULL OR Invited_By_Member_ID <> ID)
);
GO

CREATE TABLE [Identity].Wallets
(
    Wallet_ID       INT            IDENTITY(1,1) NOT NULL,
    Member_ID       UNIQUEIDENTIFIER NOT NULL,
    Balance         DECIMAL(12, 2) NOT NULL CONSTRAINT DF_Identity_Wallets_Balance DEFAULT 0.00,
    Hold_Amount     DECIMAL(12, 2) NOT NULL CONSTRAINT DF_Identity_Wallets_HoldAmount DEFAULT 0.00,
    Currency        CHAR(3)        NOT NULL CONSTRAINT DF_Identity_Wallets_Currency DEFAULT 'EGP',
    Last_Updated_At DATETIME2(3)   NOT NULL CONSTRAINT DF_Identity_Wallets_LastUpdated DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_Identity_Wallets PRIMARY KEY (Wallet_ID),
    CONSTRAINT UQ_Identity_Wallets_Member UNIQUE (Member_ID),
    CONSTRAINT CK_Identity_Wallets_Balance_NonNeg CHECK (Balance >= 0.00),
    CONSTRAINT CK_Identity_Wallets_Hold_Range CHECK (Hold_Amount >= 0.00 AND Hold_Amount <= Balance),
    CONSTRAINT CK_Identity_Wallets_Currency_Code CHECK (Currency LIKE '[A-Z][A-Z][A-Z]')
);
GO

CREATE TABLE [Logistics].Cities
(
    ID           INT           IDENTITY(1,1) NOT NULL,
    Name         NVARCHAR(60)  NOT NULL,
    Country_Code CHAR(2)       NOT NULL,

    CONSTRAINT PK_Logistics_Cities PRIMARY KEY (ID),
    CONSTRAINT CK_Identity_Cities_Name_NotBlank CHECK (LEN(LTRIM(RTRIM(Name))) > 0),
    CONSTRAINT CK_Identity_Cities_CountryCode CHECK (Country_Code IN ('EG', 'SA', 'AE')),
    CONSTRAINT UQ_Identity_Cities_Name_Country UNIQUE (Name, Country_Code)
);
GO

CREATE TABLE [Logistics].Warehouses
(
    Warehouse_ID          INT              IDENTITY(1,1) NOT NULL,
    Name                  NVARCHAR(80)     NOT NULL,
    Capacity              INT              NOT NULL,
    Latitude              DECIMAL(10, 7)   NOT NULL,
    Longitude             DECIMAL(10, 7)   NOT NULL,
    City_ID               INT              NOT NULL,
    Manager_Member_ID     UNIQUEIDENTIFIER NOT NULL,
    Management_Start_Date DATE             NOT NULL,

    CONSTRAINT PK_Logistics_Warehouses PRIMARY KEY (Warehouse_ID),
    CONSTRAINT UQ_Logistics_Warehouses_Name UNIQUE (Name),
    CONSTRAINT CK_Logistics_Warehouses_Capacity_Pos CHECK (Capacity > 0),
    CONSTRAINT CK_Logistics_Warehouses_Lat CHECK (Latitude >= -90.0 AND Latitude <= 90.0),
    CONSTRAINT CK_Logistics_Warehouses_Lon CHECK (Longitude >= -180.0 AND Longitude <= 180.0),
    CONSTRAINT UQ_Logistics_Warehouses_Manager UNIQUE (Manager_Member_ID)
);
GO

CREATE TABLE [Catalog].Categories
(
    Category_Code        INT           NOT NULL,
    English_Name         VARCHAR(50)   NOT NULL,
    Arabic_Name          NVARCHAR(50)  NULL,
    Commission_Rate      DECIMAL(4, 2) NOT NULL,
    Parent_Category_Code INT           NULL,

    CONSTRAINT PK_Catalog_Categories PRIMARY KEY (Category_Code),
    CONSTRAINT CK_Catalog_Categories_Code_Pos CHECK (Category_Code > 0),
    CONSTRAINT UQ_Catalog_Categories_EnglishName UNIQUE (English_Name),
    CONSTRAINT CK_Catalog_Categories_Commission_0_30 CHECK (Commission_Rate >= 0.00 AND Commission_Rate <= 30.00),
    CONSTRAINT CK_Catalog_Categories_NoSelfParent CHECK (Parent_Category_Code IS NULL OR Parent_Category_Code <> Category_Code)
);
GO

CREATE TABLE [Catalog].Items
(
    Item_ID              INT              IDENTITY(1,1) NOT NULL,
    Title                NVARCHAR(150)    NOT NULL,
    Description          NVARCHAR(MAX)    NULL,
    Condition_Score      TINYINT          NOT NULL,
    Specifications       NVARCHAR(MAX)    NOT NULL,
    Listed_At            DATETIME2(3)     NOT NULL CONSTRAINT DF_Catalog_Items_ListedAt DEFAULT SYSUTCDATETIME(),
    Category_Code        INT              NOT NULL,
    Seller_Member_ID     UNIQUEIDENTIFIER NOT NULL,
    Inspector_Member_ID  UNIQUEIDENTIFIER NULL,
    Warehouse_ID         INT              NULL,

    CONSTRAINT PK_Catalog_Items PRIMARY KEY (Item_ID),
    CONSTRAINT CK_Catalog_Items_Title_NotBlank CHECK (LEN(LTRIM(RTRIM(Title))) > 0),
    CONSTRAINT CK_Catalog_Items_Condition_1_10 CHECK (Condition_Score >= 1 AND Condition_Score <= 10),
    CONSTRAINT CK_Catalog_Items_Specs_IsJson CHECK (ISJSON(Specifications) = 1),
    CONSTRAINT CK_Catalog_Items_Seller_Not_Inspector CHECK (Inspector_Member_ID IS NULL OR Seller_Member_ID <> Inspector_Member_ID)
);
GO

CREATE TABLE [Catalog].Item_Photos
(
    Item_ID  INT          NOT NULL,
    Position TINYINT      NOT NULL,
    URL      VARCHAR(500) NOT NULL,
    Is_Main  BIT          NOT NULL CONSTRAINT DF_Catalog_ItemPhotos_IsMain DEFAULT 0,

    CONSTRAINT PK_Catalog_ItemPhotos PRIMARY KEY (Item_ID, Position),
    CONSTRAINT CK_Catalog_ItemPhotos_Position_1_20 CHECK (Position >= 1 AND Position <= 20),
    CONSTRAINT CK_Catalog_ItemPhotos_URL_NotBlank CHECK (LEN(LTRIM(RTRIM(URL))) > 0)
);
GO

CREATE TABLE [Bidding].Auctions
(
    Auction_ID     INT                IDENTITY(1,1) NOT NULL,
    Item_ID        INT                NOT NULL,
    Starting_Price DECIMAL(12, 2)     NOT NULL,
    Reserve_Price  DECIMAL(12, 2)     NULL,
    Bid_Increment  DECIMAL(12, 2)     NOT NULL CONSTRAINT DF_Bidding_Auctions_BidIncrement DEFAULT 50.00,
    Start_Time     DATETIMEOFFSET(0)  NOT NULL,
    End_Time       DATETIMEOFFSET(0)  NOT NULL,
    Status         VARCHAR(15)        NOT NULL CONSTRAINT DF_Bidding_Auctions_Status DEFAULT 'Draft',

    CONSTRAINT PK_Bidding_Auctions PRIMARY KEY (Auction_ID),
    CONSTRAINT CK_Bidding_Auctions_StartingPrice_Pos CHECK (Starting_Price > 0.00),
    CONSTRAINT CK_Bidding_Auctions_Reserve_Gte_Start CHECK (Reserve_Price IS NULL OR Reserve_Price >= Starting_Price),
    CONSTRAINT CK_Bidding_Auctions_Increment_Pos CHECK (Bid_Increment > 0.00),
    CONSTRAINT CK_Bidding_Auctions_End_After_Start CHECK (End_Time > Start_Time),
    CONSTRAINT CK_Bidding_Auctions_Status_Values CHECK (Status IN ('Draft', 'Live', 'Ended', 'Cancelled'))
);
GO

CREATE TABLE [Bidding].Bids
(
    Bid_ID     BIGINT           IDENTITY(1,1) NOT NULL,
    Auction_ID INT              NOT NULL,
    Member_ID  UNIQUEIDENTIFIER NOT NULL,
    Amount     DECIMAL(12, 2)   NOT NULL,
    Placed_At  DATETIME2(3)     NOT NULL CONSTRAINT DF_Bidding_Bids_PlacedAt DEFAULT SYSUTCDATETIME(),
    IP_Address VARCHAR(45)      NOT NULL,

    CONSTRAINT PK_Bidding_Bids PRIMARY KEY (Bid_ID),
    CONSTRAINT CK_Bidding_Bids_Amount_Pos CHECK (Amount > 0.00),
    CONSTRAINT CK_Bidding_Bids_IP_NotBlank CHECK (LEN(LTRIM(RTRIM(IP_Address))) > 0),
    CONSTRAINT UQ_Bidding_Bids_Auction_Amount UNIQUE (Auction_ID, Amount)
);
GO

CREATE TABLE [Bidding].Auction_Followers
(
    Member_ID   UNIQUEIDENTIFIER NOT NULL,
    Auction_ID  INT              NOT NULL,
    Followed_At DATETIME2(3)     NOT NULL CONSTRAINT DF_Bidding_AuctionFollowers_FollowedAt DEFAULT SYSUTCDATETIME(),

    CONSTRAINT PK_Bidding_AuctionFollowers PRIMARY KEY (Member_ID, Auction_ID)
);
GO

-- ==========================================
-- Task 3 — ALTER
-- ==========================================
ALTER TABLE [Identity].Members
    ADD CONSTRAINT FK_Identity_Members_Cities
        FOREIGN KEY (City_ID) REFERENCES [Logistics].Cities (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Identity_Members_InvitedBy
        FOREIGN KEY (Invited_By_Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Identity_Members_Warehouses
        FOREIGN KEY (Works_In_Warehouse_ID) REFERENCES [Logistics].Warehouses (Warehouse_ID) ON DELETE NO ACTION;

ALTER TABLE [Identity].Wallets
    ADD CONSTRAINT FK_Identity_Wallets_Members
        FOREIGN KEY (Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION;

ALTER TABLE [Logistics].Warehouses
    ADD CONSTRAINT FK_Logistics_Warehouses_Cities
        FOREIGN KEY (City_ID) REFERENCES [Logistics].Cities (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Logistics_Warehouses_Manager
        FOREIGN KEY (Manager_Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION;

ALTER TABLE [Catalog].Categories
    ADD CONSTRAINT FK_Catalog_Categories_Parent
        FOREIGN KEY (Parent_Category_Code) REFERENCES [Catalog].Categories (Category_Code) ON DELETE NO ACTION;

ALTER TABLE [Catalog].Items
    ADD CONSTRAINT FK_Catalog_Items_Categories
        FOREIGN KEY (Category_Code) REFERENCES [Catalog].Categories (Category_Code) ON DELETE NO ACTION,
    CONSTRAINT FK_Catalog_Items_Seller
        FOREIGN KEY (Seller_Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Catalog_Items_Inspector
        FOREIGN KEY (Inspector_Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Catalog_Items_Warehouses
        FOREIGN KEY (Warehouse_ID) REFERENCES [Logistics].Warehouses (Warehouse_ID) ON DELETE NO ACTION;

ALTER TABLE [Catalog].Item_Photos
    ADD CONSTRAINT FK_Catalog_ItemPhotos_Items
        FOREIGN KEY (Item_ID) REFERENCES [Catalog].Items (Item_ID) ON DELETE CASCADE;

ALTER TABLE [Bidding].Auctions
    ADD CONSTRAINT FK_Bidding_Auctions_Items
        FOREIGN KEY (Item_ID) REFERENCES [Catalog].Items (Item_ID) ON DELETE NO ACTION;

ALTER TABLE [Bidding].Bids
    ADD CONSTRAINT FK_Bidding_Bids_Auctions
        FOREIGN KEY (Auction_ID) REFERENCES [Bidding].Auctions (Auction_ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Bidding_Bids_Members
        FOREIGN KEY (Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION;

ALTER TABLE [Bidding].Auction_Followers
    ADD CONSTRAINT FK_Bidding_AuctionFollowers_Members
        FOREIGN KEY (Member_ID) REFERENCES [Identity].Members (ID) ON DELETE NO ACTION,
    CONSTRAINT FK_Bidding_AuctionFollowers_Auctions
        FOREIGN KEY (Auction_ID) REFERENCES [Bidding].Auctions (Auction_ID) ON DELETE NO ACTION;
GO

-- 3.2
ALTER TABLE [Identity].Members
    ADD App_Language CHAR(2) NOT NULL
        CONSTRAINT DF_Identity_Member_App_Language DEFAULT 'ar'
        CONSTRAINT CK_Identity_Member_App_Language CHECK (App_Language IN ('ar', 'en'));
GO

-- 3.3
ALTER TABLE [Catalog].Items
    ADD Is_Featured BIT NOT NULL
        CONSTRAINT DF_Catalog_Items_IsFeatured DEFAULT 0;
GO

-- 3.4
ALTER TABLE [Bidding].Bids
    DROP CONSTRAINT CK_Bidding_Bids_IP_NotBlank;
GO

EXEC sp_rename '[Bidding].Bids.IP_Address', 'DeviceIp', 'COLUMN';
GO

ALTER TABLE [Bidding].Bids
    ADD CONSTRAINT CK_Bidding_Bids_DeviceIp_NotBlank CHECK (LEN(LTRIM(RTRIM(DeviceIp))) > 0);
GO

ALTER TABLE [Logistics].Warehouses
    DROP CONSTRAINT CK_Logistics_Warehouses_Capacity_Pos;
GO

EXEC sp_rename '[Logistics].Warehouses.Capacity', 'MaxItems', 'COLUMN';
GO

ALTER TABLE [Logistics].Warehouses
    ADD CONSTRAINT CK_Logistics_Warehouses_MaxItems_NonNeg CHECK (MaxItems >= 0);
GO

-- 3.5
ALTER TABLE [Identity].Members
    ALTER COLUMN FullName NVARCHAR(150) NOT NULL;
GO

-- 3.6
ALTER TABLE [Logistics].Warehouses
    DROP CONSTRAINT CK_Logistics_Warehouses_MaxItems_NonNeg;
GO

ALTER TABLE [Logistics].Warehouses
    ALTER COLUMN MaxItems SMALLINT NOT NULL;
GO

ALTER TABLE [Logistics].Warehouses
    ADD CONSTRAINT CK_Logistics_Warehouses_MaxItems_Pos CHECK (MaxItems > 0);
GO

-- 3.7
ALTER TABLE [Catalog].Categories
    DROP CONSTRAINT CK_Catalog_Categories_Commission_0_30;
GO

ALTER TABLE [Catalog].Categories
    ADD CONSTRAINT CK_Catalog_Categories_Commission_0_25 CHECK (Commission_Rate > 0 AND Commission_Rate <= 25);
GO

-- 3.8
ALTER TABLE [Bidding].Auctions
    DROP CONSTRAINT CK_Bidding_Auctions_Status_Values;
GO

ALTER TABLE [Bidding].Auctions
    DROP CONSTRAINT DF_Bidding_Auctions_Status;
GO

ALTER TABLE [Bidding].Auctions
    ADD CONSTRAINT CK_Bidding_Auctions_Status_Values CHECK (Status IN ('PendingReview', 'Cancelled', 'Ended', 'Live', 'Draft'));
GO

ALTER TABLE [Bidding].Auctions
    ADD CONSTRAINT DF_Bidding_Auctions_Status DEFAULT 'PendingReview' FOR Status;
GO

-- 3.9
-- WITH CHECK validates existing rows against the new constraint
ALTER TABLE [Bidding].Auctions
    ADD Buy_Now_Price DECIMAL(12, 2) NULL;
GO

ALTER TABLE [Bidding].Auctions
    WITH CHECK ADD CONSTRAINT CK_Bidding_Auctions_BuyNow_Gt_Start
        CHECK (Buy_Now_Price IS NULL OR Buy_Now_Price > Starting_Price);
GO

-- 3.10
ALTER TABLE [Identity].Members
    ADD CONSTRAINT UQ_Identity_Members_PhoneNumber UNIQUE (PhoneNumber);
GO

-- 3.11
ALTER TABLE [Identity].Members
    ADD Verfied_At DATETIME2(3) NULL;
GO

ALTER TABLE [Identity].Members
    DROP CONSTRAINT DF_Identity_Members_IsVerified;
GO

ALTER TABLE [Identity].Members
    DROP COLUMN IS_Verfied;
GO

-- 3.12
CREATE SCHEMA [MARKETING];
GO

ALTER SCHEMA [MARKETING] TRANSFER OBJECT::[Bidding].Auction_Followers;
GO