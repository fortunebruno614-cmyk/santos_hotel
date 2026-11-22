# How to Use Santo Hotel

**A simple guide for anyone — even if you are not a computer expert.**

Santo Hotel is a website + a set of control rooms ("consoles") for a hotel.
Think of it like a big building with **three doors**:

| Door | Who it is for | Web address (when running on your own computer) |
| --- | --- | --- |
| 🚪 **Guest website** | People who want to book a room | `http://localhost:3000` |
| 🚪 **Staff console** | Hotel workers (reception, manager, admin) | `http://localhost:3000/staff/login` |
| 🚪 **Platform console** | The owner of the whole hotel marketplace | `http://localhost:3000/platform/login` |

> 💡 In real life the address will be something like `https://santohotel.com`.
> `localhost:3000` just means "the copy running on this computer."

That is the whole idea. The rest of this guide explains each door, step by step.

---

## Part 1 — The Guest Website (booking a room)

This is the fun part: pretending you are a traveller looking for a place to sleep.

### Step 1: Make an account first

You need an account before you can book. It is free and takes one minute.

1. Open the website.
2. Click **Log in** (top right) or **Sign up**.
3. You can either:
   - click **Continue with Google**, or
   - type your **first name**, **last name**, **email**, and a **password**.
4. Your password must be at least **8 characters** and include a **number**.
5. Click **Create account**.
6. Now click **Sign in** and log in with the same email and password.

> 🧠 **What is an account?** It is your own little locker on the website.
> Your bookings and details are kept inside it, so nobody else can see them.

### Step 2: Say what kind of stay you want

On the home page you will see a small search box. It is like telling a genie
what you wish for.

1. Pick a **check-in** date (the day you arrive).
2. Pick a **check-out** date (the day you leave).
   - Check-out must be **after** check-in. The website will complain if it is not.
3. Choose how many **adults**, **children**, and **rooms** you need.
4. Click **Search availability**.

You will now see a list of rooms that are free for those dates.

### Step 3: Pick a room

Each room card shows a picture, the room name, how many guests fit, and the
price per night.

- Click **View details** to see bigger photos and more information.
- Click **Select room** (or **Choose this room**) when you find one you like.

You can also use the **List / Map** buttons at the top of the room list. Map view
shows the hotel on a map. If the map is not set up, the list still works fine.

### Step 4: Fill in your guest details

The checkout page has **three little steps**:

1. **Guest details** — your name, email, phone, ID type and ID number.
   - You can also write a **special request** (for example, "a quiet room").
2. **Review booking** — check that the dates, room, and price are correct.
   - Tick the box that says you accept the cancellation terms.
3. **Confirmation** — click **Complete reservation**.

> ⚠️ If you see "An account is required to book online," it means you forgot
> to log in. Go back to Step 1.

### Step 5: Save your booking reference

After you finish, you get a confirmation page with a **booking reference** that
looks like this:

```
SH-2026-000123
```

This is your ticket. Write it down or keep the page open. You will need it if you
want to pay, cancel, or ask the hotel a question.

### Step 6: Pay

On the confirmation page, choose how you want to pay.

- **Pay now** uses a card.
- **Pay by bank transfer** sends the money straight from a bank account.
  For real payments, the safe payment page shows the hotel's bank details and a
  reference to include with the transfer. The booking is marked **paid** only
  after the money actually arrives.
- In practice/test mode, both buttons pretend the payment worked.
- **Simulate declined card** pretends the card failed — this is only for testing.

When payment works, the page will say the reservation is **paid in full**.
If you do not pay, the room is **held** but not fully confirmed yet.

### Step 7: See or cancel your bookings

1. Click **My Bookings** (top right).
2. You will see **upcoming stays** and **past stays**.
3. Click **View reservation** to open a booking.
4. If it is still allowed, click **Cancel reservation**.

> 📌 You can usually cancel **for free** until a certain number of hours before
> check-in. After that, the hotel's rules apply. The page tells you the deadline.

### Other helpful buttons on the guest site

| Button / page | What it does |
| --- | --- |
| **Rooms & Suites** | Shows every room type. |
| **Offers** | Special packages and deals. |
| **Flights** | Shows live aeroplanes near the hotel. Type a flight number to track one. |
| **The Hotel** | Photos, facilities, and common questions. |
| **Contact** | Sends a message to the hotel team. |
| **Language switcher** | Changes the website language (English, French, Arabic). |
| **Currency switcher** | Shows prices in a different currency for display. You still pay in the hotel's currency. |
| **Weather widget** | Shows today's weather and a short forecast. |
| **Concierge chat** | A friendly robot helper that can answer questions about rooms and bookings. |

> 🧠 The concierge chat can also check availability and take a reservation for
> you, but a grown-up should always check the details before paying.

---

## Part 2 — The Staff Console (for hotel workers)

This is the "back office" where the hotel team runs everything. Guests never
see this part.

### Step 1: Sign in

1. Go to `http://localhost:3000/staff/login`.
2. Type your **staff email** and **password**.
3. Click **Sign in to the console**.

> 🧪 Practice logins on a test computer:
>
> - Admin: `admin@santohotel.test` / `SantoAdmin2026`
> - Staff: `staff@santohotel.test` / `Staff123!`
>
> These are pretend accounts. **Never use them on a real hotel website.**

### Step 2: Find your way around

The top bar has the main sections:

| Section | What it is for |
| --- | --- |
| **Dashboard** | A quick picture of today: money, bookings, rooms. |
| **Financials** | Payments, refunds, and money reports. |
| **Customers** | Guest profiles and contact details. |
| **Operations** | The big list of reservations. |
| **Reports** | Audit history and downloadable reports. |
| **Insights** | Charts and trends. |
| **Employees** | Staff accounts and permissions. |

Below that is a second row called **Manage**:

| Item | What it is for |
| --- | --- |
| **Portfolio** | All the hotels in the group. |
| **Rooms** | Every physical room and its cleanliness/repair status. |
| **Room types** | The kinds of rooms guests can book. |
| **Amenities** | The extras (pool, Wi-Fi, breakfast…). |
| **Rates** | The prices for each room and date. |
| **Promotions** | Discount codes and special offers. |
| **Content** | The words and pictures on the public website. |
| **Settings** | Hotel details, address, check-in times, cancellation rules. |
| **Audit** | A diary of who changed what, and when. |
| **Notifications** | Email settings and test emails. |

### Step 3: Do the daily jobs

**A. Look at today's reservations**

1. Click **Operations** (or **Bookings**).
2. Use the search box to find a guest by **booking reference**, **name**, or
   **room number**.
3. Use the filters to show only **Confirmed**, **Checked in**, and so on.
4. Click a row to open that reservation.

**B. Move a booking along**

Inside a reservation you will see action buttons. A booking normally moves like
this:

```
Pending → Confirmed → Checked in → Checked out
```

You can also **Cancel reservation** or **Mark no-show** when the rules allow it.

- **Confirm** means "we promise this room."
- **Check in** only works on the arrival day.
- **Check out** finishes the stay.
- The console will refuse a move that is not allowed (for example, checking in
  before the arrival date).

**C. Take a booking at the front desk**

1. Go to **Operations**.
2. Click **New booking**.
3. Choose the guest, dates, and rooms.
4. Save it. The console checks availability for you.

**D. Handle money**

1. Open the reservation.
2. Use the **payment** buttons to record a payment or issue a refund.
3. Check **Financials** to see the money side of the whole hotel.

**E. Keep rooms in shape**

1. Go to **Rooms**.
2. Change a room's status when it is cleaned, being repaired, or out of service.
3. A room that is "not ready" cannot be checked in — the console protects you.

> 🛡️ **Why so many rules?** The software is like a careful referee. It stops
> double bookings, double payments, and accidental date mistakes. If a button
> refuses, read the message — it is trying to protect the hotel.

---

## Part 3 — The Platform Console (for the marketplace owner)

This door is for the person who owns the whole system, not just one hotel.

1. Go to `http://localhost:3000/platform/login`.
2. Sign in with a **platform operator** account.
3. The left menu has:
   - **Dashboard** — the whole marketplace at a glance.
   - **Organizations** — hotel companies using the system.
   - **Properties** — every hotel building.
   - **Verification** — approve new hotels and their business documents (KYC).
   - **Analytics** — money and booking trends across all hotels.
   - **Activity** — a log of important actions.
   - **Notifications** — the delivery inbox for reservation and payment emails
     sent by every hotel.
   - **Operators** — people who can use the platform console.

Each hotel sets its own alert address under **Admin → Notifications**. Platform
operators can review every sent message at **Platform → Notifications**.

Typical job: a new hotel signs up, uploads its business licence, and waits for
the platform team to **approve** it. Until approval, the hotel is not live.

---

## Part 4 — Running the Software on Your Own Computer

This part is for a grown-up helper. A kid can read it, but an adult should type
the commands.

### What you need first

- **Node.js** version 20 or newer
- **Docker** (the easy way to run the database) — or a local PostgreSQL
- **Git**

### The five commands

Open a terminal in the project folder and run:

```bash
npm install
docker compose up -d
npm run db:migrate
npm run db:seed
npm run dev
```

Then open `http://localhost:3000` in a browser.

**What each command does:**

| Command | Kid translation |
| --- | --- |
| `npm install` | Unpack all the tools the website needs. |
| `docker compose up -d` | Start the database — the big cupboard where data lives. |
| `npm run db:migrate` | Build the cupboards and shelves. |
| `npm run db:seed` | Put example rooms, guests, and bookings inside. |
| `npm run dev` | Turn the website on. |

To stop it, press `Ctrl + C` in the terminal, then run:

```bash
docker compose down
```

> 🧰 If Docker is not available, a grown-up can use the built-in practice
> database instead: run `npm run db:pglite` in its own terminal, then
> `npm run db:deploy` and `npm run db:seed` once.

More setup details live in [setup.md](setup.md).

---

## Part 5 — Words You Will See (a mini dictionary)

| Word | What it means |
| --- | --- |
| **Booking / Reservation** | A promise that a room is yours for certain dates. |
| **Check-in** | The day you arrive and get your room. |
| **Check-out** | The day you leave. |
| **Reference** | The short code for one booking, like `SH-2026-000123`. |
| **Availability** | Whether a room is free on your dates. |
| **Rate** | The price for one night. |
| **Promotion** | A discount, usually with a code. |
| **Refund** | Giving money back to a guest. |
| **Console** | A control room for workers. |
| **KYC** | "Know your customer" — checking that a business is real. |
| **Tenant / Organization** | One hotel company using the system. |
| **Dashboard** | A page of quick facts and numbers. |

---

## Part 6 — Safety Rules

1. **Never share your password.** Not even with a friend.
2. **Use pretend money while practising.** The test payment buttons are there
   so you do not need a real card.
3. **Do not put real secrets in the code.** Passwords and API keys go in a
   private settings file, never in a shared document.
4. **Ask before cancelling.** A cancellation can cost money in real life.
5. **If something looks wrong, stop and ask a grown-up.** The software usually
   explains the problem in a red message.

---

## Part 7 — If Something Does Not Work

| Problem | Try this |
| --- | --- |
| The page will not open | Is `npm run dev` still running? Look at the terminal. |
| "Can't reach database server" | Start the database: `docker compose up -d`. |
| "An account is required" | Log in first, then book. |
| "Those rooms are no longer available" | Pick different dates or another room. |
| Payment button does nothing | Wait a moment; then refresh the page and try again. |
| The map is missing | The map needs an extra key. The room list still works. |
| The chat helper is offline | Use the **Contact** page instead. |
| You forgot your reference | Sign in and open **My Bookings**. |

---

## The One-Sentence Version

**Guests search, choose, book, and pay; hotel workers confirm, check in, and
manage rooms and money; the platform owner approves hotels — and every door is
protected by a login.**
