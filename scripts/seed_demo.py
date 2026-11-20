"""Seed script to populate a rich demo database (data/demo.db) with realistic Indian spending."""
from datetime import datetime, timezone
import os
from pathlib import Path
import random
import sys

# Add fintrack/backend to path
ROOT_DIR = Path(__file__).resolve().parent.parent
BACKEND_DIR = ROOT_DIR / "fintrack" / "backend"
sys.path.insert(0, str(BACKEND_DIR))

# Point to demo.db
os.environ["FINTRACK_DB"] = "demo"
DEMO_DB_PATH = BACKEND_DIR / "data" / "demo.db"
os.environ["FINTRACK_DB_PATH"] = str(DEMO_DB_PATH)

from app.db import get_connection, init_db


def seed_demo_data():
    print(f"Creating demo database at {DEMO_DB_PATH}...")
    if DEMO_DB_PATH.exists():
        DEMO_DB_PATH.unlink()

    init_db(DEMO_DB_PATH)
    conn = get_connection(DEMO_DB_PATH)

    now_iso = datetime.now(timezone.utc).isoformat()

    # 1. Ensure accounts exist
    conn.execute(
        """
        INSERT OR IGNORE INTO accounts (id, name, type, currency, created_at)
        VALUES
            ('acc_cash_default', 'Cash Wallet', 'cash', 'INR', ?),
            ('acc_hdfc_salary', 'HDFC Salary Account', 'bank', 'INR', ?)
        """,
        (now_iso, now_iso),
    )

    transactions = []

    # Months: Sep 2026, Oct 2026, Nov 2026
    months = [
        (2026, 9, 30, "September"),
        (2026, 10, 31, "October"),
        (2026, 11, 21, "November"),
    ]

    random.seed(42)  # Deterministic seed for reproducible testing

    for year, month, max_day, m_name in months:
        # Salary on 1st
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-01T09:00:00Z",
            "amount_minor": 8500000,  # ₹85,000
            "direction": "credit",
            "merchant_raw": "INFOSYS TECH SALARY CREDIT",
            "merchant_norm": "INFOSYS SALARY",
            "category_id": "cat_salary",
            "source": "csv",
            "external_ref": f"SAL_{year}_{month}",
            "is_transfer": 0,
            "notes": "Monthly salary",
        })

        # House Rent on 2nd (Transfer)
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-02T10:00:00Z",
            "amount_minor": 2200000,  # ₹22,000
            "direction": "debit",
            "merchant_raw": "FUNDS TRANSFER TO LANDLORD SHARMA",
            "merchant_norm": "LANDLORD RENT",
            "category_id": "cat_rent",
            "source": "csv",
            "external_ref": f"RENT_{year}_{month}",
            "is_transfer": 1,
            "notes": "House rent transfer",
        })

        # Credit card bill on 5th (Transfer)
        cc_bill = 1450000 if month != 10 else 1850000  # Diwali shopping in Oct
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-05T12:00:00Z",
            "amount_minor": cc_bill,
            "direction": "debit",
            "merchant_raw": "CREDIT CARD PAYMENT HDFC BANK",
            "merchant_norm": "CREDIT CARD PAYMENT",
            "category_id": "cat_cc_bill",
            "source": "csv",
            "external_ref": f"CC_{year}_{month}",
            "is_transfer": 1,
            "notes": "CC monthly bill",
        })

        # SIP Mutual fund on 10th (Transfer)
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-10T11:00:00Z",
            "amount_minor": 1000000,  # ₹10,000
            "direction": "debit",
            "merchant_raw": "ACH DEBIT ZERODHA BROKING LTD",
            "merchant_norm": "ZERODHA",
            "category_id": "cat_investment_funding",
            "source": "csv",
            "external_ref": f"SIP_{year}_{month}",
            "is_transfer": 1,
            "notes": "Monthly SIP transfer",
        })

        # Monthly Utilities & Subscriptions
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-06T18:00:00Z",
            "amount_minor": 64900,  # ₹649
            "direction": "debit",
            "merchant_raw": "NETFLIX ENTERTAINMENT IN",
            "merchant_norm": "NETFLIX",
            "category_id": "cat_subscriptions",
            "source": "csv",
            "external_ref": f"NETFLIX_{year}_{month}",
            "is_transfer": 0,
            "notes": None,
        })
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-07T14:00:00Z",
            "amount_minor": 11900,  # ₹119
            "direction": "debit",
            "merchant_raw": "SPOTIFY INDIA SERVICES",
            "merchant_norm": "SPOTIFY",
            "category_id": "cat_subscriptions",
            "source": "csv",
            "external_ref": f"SPOTIFY_{year}_{month}",
            "is_transfer": 0,
            "notes": None,
        })
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-08T16:00:00Z",
            "amount_minor": 99900,  # ₹999
            "direction": "debit",
            "merchant_raw": "AIRTEL BROADBAND FIBER",
            "merchant_norm": "AIRTEL",
            "category_id": "cat_mobile_internet",
            "source": "csv",
            "external_ref": f"AIRTEL_{year}_{month}",
            "is_transfer": 0,
            "notes": "Fiber internet",
        })
        transactions.append({
            "account_id": "acc_hdfc_salary",
            "ts": f"{year:04d}-{month:02d}-12T11:00:00Z",
            "amount_minor": 178000,  # ₹1,780
            "direction": "debit",
            "merchant_raw": "MAHADISCOM ELECTRICITY BILL",
            "merchant_norm": "MAHADISCOM",
            "category_id": "cat_electricity",
            "source": "csv",
            "external_ref": f"ELEC_{year}_{month}",
            "is_transfer": 0,
            "notes": "Electricity bill",
        })

        # Recurring Day-to-Day Micro & Daily Transactions
        for day in range(1, max_day + 1):
            date_str = f"{year:04d}-{month:02d}-{day:02d}"

            # Frequent Chai & Snacks (Cash, under ₹100!)
            if day % 2 == 0 or day % 3 == 0:
                chai_amt = random.choice([1500, 2000, 2500, 3000, 4500])  # ₹15 - ₹45
                transactions.append({
                    "account_id": "acc_cash_default",
                    "ts": f"{date_str}T16:30:00Z",
                    "amount_minor": chai_amt,
                    "direction": "debit",
                    "merchant_raw": "Raju Chai Tapri",
                    "merchant_norm": "RAJU CHAI",
                    "category_id": "cat_snacks_coffee",
                    "source": "manual",
                    "external_ref": None,
                    "is_transfer": 0,
                    "notes": "Evening cutting chai",
                })

            # Metro / Local Transit (under ₹100!)
            if day % 2 == 1:
                metro_amt = random.choice([2500, 3500, 4000])  # ₹25 - ₹40
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T09:15:00Z",
                    "amount_minor": metro_amt,
                    "direction": "debit",
                    "merchant_raw": "MUMBAI METRO ONE SMARTCARD RECHARGE",
                    "merchant_norm": "METRO",
                    "category_id": "cat_public_transit",
                    "source": "csv",
                    "external_ref": f"METRO_{year}_{month}_{day}",
                    "is_transfer": 0,
                    "notes": None,
                })

            # Swiggy / Zomato deliveries (2-3 times a week)
            if day in (3, 7, 11, 14, 18, 22, 26, 29):
                app_choice = "SWIGGY" if day % 2 == 0 else "ZOMATO"
                food_amt = random.choice([26000, 34000, 42000, 55000])  # ₹260 - ₹550
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T20:15:00Z",
                    "amount_minor": food_amt,
                    "direction": "debit",
                    "merchant_raw": f"UPI/CR/{random.randint(10000000, 99999999)}/{app_choice}/HDFC",
                    "merchant_norm": app_choice,
                    "category_id": "cat_food_delivery",
                    "source": "csv",
                    "external_ref": f"UPI_{random.randint(1000000000, 9999999999)}",
                    "is_transfer": 0,
                    "notes": "Dinner order",
                })

            # Groceries (Blinkit / Zepto / DMart)
            if day in (4, 12, 19, 27):
                store = "BLINKIT" if day in (4, 19) else "ZEPTO"
                groc_amt = random.choice([32000, 48000, 65000])
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T11:30:00Z",
                    "amount_minor": groc_amt,
                    "direction": "debit",
                    "merchant_raw": f"UPI/CR/{random.randint(10000000, 99999999)}/{store}/ICICI",
                    "merchant_norm": store,
                    "category_id": "cat_groceries",
                    "source": "csv",
                    "external_ref": f"UPI_{random.randint(1000000000, 9999999999)}",
                    "is_transfer": 0,
                    "notes": "Quick groceries",
                })

            # Big monthly grocery run on 6th
            if day == 6:
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T17:00:00Z",
                    "amount_minor": 412000,  # ₹4,120
                    "direction": "debit",
                    "merchant_raw": "POS 412345XXXXXX1234 DMART KOTHUD PUNE",
                    "merchant_norm": "DMART",
                    "category_id": "cat_groceries",
                    "source": "csv",
                    "external_ref": f"POS_{year}_{month}_06",
                    "is_transfer": 0,
                    "notes": "Monthly DMart groceries",
                })

            # Cabs / Autos
            if day in (5, 13, 21, 28):
                uber_amt = random.choice([28000, 36000, 49000])
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T22:30:00Z",
                    "amount_minor": uber_amt,
                    "direction": "debit",
                    "merchant_raw": f"UPI/CR/{random.randint(10000000, 99999999)}/UBER/HDFC",
                    "merchant_norm": "UBER",
                    "category_id": "cat_cabs",
                    "source": "csv",
                    "external_ref": f"UPI_{random.randint(1000000000, 9999999999)}",
                    "is_transfer": 0,
                    "notes": "Late night cab",
                })

            # Uncategorized / Unknown merchants (a few to test the Needs Category filter!)
            if day == 9:
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T15:00:00Z",
                    "amount_minor": 35000,  # ₹350
                    "direction": "debit",
                    "merchant_raw": f"UPI/CR/11223344/VIBGYOR PRINT EMPORIUM/SBI",
                    "merchant_norm": "VIBGYOR PRINT",
                    "category_id": None,
                    "source": "csv",
                    "external_ref": f"UPI_UNCAT_{year}_{month}_1",
                    "is_transfer": 0,
                    "notes": None,
                })
            if day == 17:
                transactions.append({
                    "account_id": "acc_hdfc_salary",
                    "ts": f"{date_str}T19:30:00Z",
                    "amount_minor": 12000,  # ₹120 (under ₹100 range)
                    "direction": "debit",
                    "merchant_raw": "UPI/CR/55667788/SRI LAXMI TRADERS/AXIS",
                    "merchant_norm": "SRI LAXMI TRADERS",
                    "category_id": None,
                    "source": "csv",
                    "external_ref": f"UPI_UNCAT_{year}_{month}_2",
                    "is_transfer": 0,
                    "notes": None,
                })

    import uuid
    for t in transactions:
        t_id = str(uuid.uuid4())
        conn.execute(
            """
            INSERT INTO transactions (
                id, account_id, ts, amount_minor, currency, direction,
                merchant_raw, merchant_norm, category_id, source,
                external_ref, is_transfer, notes, created_at
            )
            VALUES (?, ?, ?, ?, 'INR', ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                t_id,
                t["account_id"],
                t["ts"],
                t["amount_minor"],
                t["direction"],
                t["merchant_raw"],
                t["merchant_norm"],
                t["category_id"],
                t["source"],
                t["external_ref"],
                t["is_transfer"],
                t["notes"],
                now_iso,
            ),
        )

    conn.commit()
    count = conn.execute("SELECT COUNT(*) as c FROM transactions").fetchone()["c"]
    conn.close()
    print(f"Successfully seeded {count} transactions across Sep-Nov 2026 into {DEMO_DB_PATH}")


if __name__ == "__main__":
    seed_demo_data()
