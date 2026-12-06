# BidNile Database Engineering Documentation

## 1. Schemas, Tables, and Domain Separation

BidNile is organized into Five functional schemas for preventing Naming Collisions and isolating Security Permissions.

| Schema            | Tables                               |
| :---------------- | :----------------------------------- |
| **`[Identity]`**  | `Members`, `Wallets`                 |
| **`[Logistics]`** | `Cities`, `Warehouses`               |
| **`[Catalog]`**   | `Categories`, `Items`, `Item_Photos` |
| **`[Bidding]`**   | `Auctions`,`Bids`                    |
| **`[Marketing]`** | `Auction_Followers`                  |

---

## 2. Relationship Types & Relational Mapping in BidNile

| Relationship Type | Where It Exists in BidNile |
| :--- | | :--- |
| **1:1 (One-to-One)** | `Members`-- `Wallets` |
| **1:N (One-to-Many)** | `Cities` -- `Members` |
| **M:N (Many-to-Many)** | `Members` -- `Auctions` |
| **Recursive (Self-Referencing)** | `Members.Invited_By_Member_ID` -- `Members.Member_ID` |
| **Circular** | `Members.Works_In_Warehouse_ID` |
| **Weak Entity** | `Item_Photos` (dependent on `Items`) | Mapped using the parent key (`Item_ID`)|

---

## 3. Data Type Engineering Rationale

- **`UNIQUEIDENTIFIER` (`Members`):** Prevents ID enumeration; `NEWSEQUENTIALID()` reduces index fragmentation.
- **`BIGINT` (`Bids`):** because we have huge number of Bids and avoiding Int Overflow.
- **GPS vs. Money:** Minor rounding in coordinates is acceptable; money requires `DECIMAL(12,2)` for exact decimal precision.
- **`DATETIMEOFFSET(0)` (`Auctions`):** to avoids DST/time-zone ambiguity.

---

## 5. Table Population Order and Dependency Rationale

To satisfy all active `FOREIGN KEY` and `CHECK` constraints without reference violations:

`Cities` $\rightarrow$ `Categories` $\rightarrow$ `Members` (`Works_In_Warehouse_ID = NULL`) $\rightarrow$ `Warehouses` $\rightarrow$ `UPDATE Members` $\rightarrow$ `Wallets` $\rightarrow$ `Items` $\rightarrow$ `Item_Photos` $\rightarrow$ `Auctions` $\rightarrow$ `Bids` $\rightarrow$ `Auction_Followers`.
the Arrangement saving dependencies from any error

---

## 6. Errors in Tasks 3.6 and 3.11 & Their Resolutions

- **Error Encountered:** `Msg 5074: The object 'CK_Logistics_Warehouses_Capacity_Pos' is dependent on column 'MaxItems'. ALTER TABLE ALTER COLUMN MaxItems failed because one or more objects access this column.`

* **3.6:** Drop the `MaxItems` constraint first, alter type to `SMALLINT`, then re-add the constraint.

- **Error Encountered:** `Msg 5074: The object 'DF_Identity_Members_IsVerified' is dependent on column 'Is_Verified'. ALTER TABLE DROP COLUMN Is_Verified failed because one or more objects access this column.`

* **3.11:** Drop the `DEFAULT` constraint on the verification column first, then drop the column.

---

## 7. Task 5 — Hand Trace (Transaction & Escrow Bid Lifecycle)

A valid bid places a hold (`Hold_Amount <= Balance`) and commits; invalid actions (duplicate bid or hold exceeding balance) are rejected and rolled back; a higher bid places a new hold and releases the previous bidder's hold. |
