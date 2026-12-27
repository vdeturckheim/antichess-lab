.bail on
.mode tabs
PRAGMA cache_size=-524288;
BEGIN IMMEDIATE;
CREATE TABLE evidence(
 opening TEXT NOT NULL,
 path TEXT NOT NULL,
 position TEXT NOT NULL,
 fullmove INTEGER NOT NULL CHECK(fullmove>0),
 verdict INTEGER NOT NULL CHECK(verdict IN(-1,0,1)),
 archive TEXT NOT NULL,
 start INTEGER NOT NULL CHECK(start>=0),
 bytes INTEGER NOT NULL CHECK(bytes>=0),
 CHECK((verdict=0 AND archive='' AND bytes=0) OR
       (verdict<>0 AND archive<>'' AND bytes>0)),
 PRIMARY KEY(opening,path)
) WITHOUT ROWID;
.import rows.tsv evidence
CREATE INDEX by_position ON evidence(position,bytes) WHERE verdict<>0;
CREATE VIEW solved AS SELECT * FROM evidence WHERE verdict<>0;
CREATE VIEW frontier AS SELECT * FROM evidence WHERE verdict=0;
CREATE TEMP TABLE audit(n INTEGER CHECK(n=0));
INSERT INTO audit SELECT count(*) FROM
 (SELECT position FROM solved GROUP BY position HAVING min(verdict)<>max(verdict));
PRAGMA user_version=1;
COMMIT;
PRAGMA quick_check;
SELECT opening,verdict,count(*) FROM evidence GROUP BY opening,verdict;
