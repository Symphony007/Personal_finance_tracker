import sqlite3, sys, itertools
db = sqlite3.connect(":memory:")
db.execute("PRAGMA foreign_keys=ON")
sql = open(sys.argv[1]).read()
db.executescript(sql)
now = 1_700_000_000_000
ok = fail = 0
def expect(name, fn, should_fail):
    global ok, fail
    try:
        fn(); res = False
    except sqlite3.Error as e:
        res = True
    if res == should_fail: ok += 1
    else:
        fail += 1; print("FAIL:", name)
def ins(id, kind, acc, amt, to=None, cat=None, refund=None, day="2026-12-01"):
    db.execute("""INSERT INTO transactions(id,kind,account_id,to_account_id,amount_minor,currency,category_id,refund_of_id,occurred_on,created_at,updated_at)
                  VALUES(?,?,?,?,?,'INR',?,?,?,?,?)""", (id,kind,acc,to,amt,cat,refund,day,now,now))
for a in ("A","B"):
    db.execute("INSERT INTO accounts(id,name,kind,currency,created_at,updated_at) VALUES(?,?,'bank','INR',?,?)",(a,a,now,now))
db.execute("INSERT INTO categories(id,name,kind,created_at,updated_at) VALUES('food','Food','expense',?,?)",(now,now))
ins("t1","expense","A",50000,cat="food")
expect("transfer needs to_account", lambda: ins("x","transfer","A",100), True)
expect("transfer to self", lambda: ins("x","transfer","A",100,to="A"), True)
expect("transfer with category", lambda: ins("x","transfer","A",100,to="B",cat="food"), True)
expect("valid transfer", lambda: ins("t2","transfer","A",100,to="B"), False)
expect("expense with to_account", lambda: ins("x","expense","A",100,to="B"), True)
expect("zero amount", lambda: ins("x","expense","A",0), True)
expect("negative amount", lambda: ins("x","expense","A",-5), True)
expect("bad date", lambda: ins("x","expense","A",5,day="2026-1-1"), True)
expect("unknown account FK", lambda: ins("x","expense","Z",5), True)
expect("refund of expense", lambda: ins("r1","refund","A",100,refund="t1"), False)
expect("refund of transfer", lambda: ins("r2","refund","A",100,refund="t2"), True)
expect("refund_of on expense", lambda: ins("x","expense","A",5,refund="t1"), True)
expect("hard delete blocked", lambda: db.execute("DELETE FROM transactions WHERE id='t1'"), True)
expect("delete account with txns blocked", lambda: db.execute("DELETE FROM accounts WHERE id='A'"), True)
# splits
db.execute("INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s1','t1','food',30000,?)",(now,))
expect("split overflow", lambda: db.execute("INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s2','t1','food',30000,?)",(now,)), True)
expect("split exact remainder", lambda: db.execute("INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s3','t1','food',20000,?)",(now,)), False)
# portfolio
db.execute("INSERT INTO instruments(id,asset_class,symbol,name,currency,created_at,updated_at) VALUES('i1','equity','NSE:X','X','INR',?,?)",(now,now))
expect("buy needs qty", lambda: db.execute("INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,created_at,updated_at) VALUES('p','i1','buy','2026-01-01',?,?)",(now,now)), True)
expect("split needs ratio", lambda: db.execute("INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,created_at,updated_at) VALUES('p','i1','split','2026-01-01',?,?)",(now,now)), True)
expect("valid buy", lambda: db.execute("INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,qty,unit_price,created_at,updated_at) VALUES('p1','i1','buy','2026-01-01','10.5','100.25',?,?)",(now,now)), False)
expect("dup symbol", lambda: db.execute("INSERT INTO instruments(id,asset_class,symbol,name,currency,created_at,updated_at) VALUES('i2','equity','NSE:X','X','INR',?,?)",(now,now)), True)
expect("outbox dup op_id", lambda: [db.execute("INSERT INTO outbox(op_id,entity,entity_id,op,base_rev,created_at) VALUES('op1','transactions','t1','upsert',1,?)",(now,)) for _ in range(2)], True)
# invariant: transfers excluded from spending
spend = db.execute("SELECT COALESCE(SUM(amount_minor),0) FROM transactions WHERE kind='expense' AND deleted_at IS NULL").fetchone()[0]
refunds = db.execute("SELECT COALESCE(SUM(amount_minor),0) FROM transactions WHERE kind='refund' AND deleted_at IS NULL").fetchone()[0]
assert spend == 50000 and refunds == 100, (spend, refunds)
# account balance invariant
bal = db.execute("""SELECT a.id, a.opening_minor
 + COALESCE(SUM(CASE WHEN t.account_id=a.id AND t.kind IN ('income','refund') THEN t.amount_minor
                     WHEN t.account_id=a.id AND t.kind IN ('expense','transfer') THEN -t.amount_minor ELSE 0 END),0)
 + COALESCE(SUM(CASE WHEN t.to_account_id=a.id THEN COALESCE(t.to_amount_minor,t.amount_minor) ELSE 0 END),0)
 FROM accounts a LEFT JOIN transactions t ON t.deleted_at IS NULL AND (t.account_id=a.id OR t.to_account_id=a.id) GROUP BY a.id""").fetchall()
total = sum(b[1] for b in bal)
assert total == -50000 + 100, total   # transfer nets to zero; expense -50000; refund +100
print("integrity check:", db.execute("PRAGMA integrity_check").fetchone()[0], "| fk violations:", len(db.execute("PRAGMA foreign_key_check").fetchall()))
print(f"constraint tests passed={ok} failed={fail}; invariants OK (transfer nets zero, spend excludes transfers)")
sys.exit(1 if fail else 0)