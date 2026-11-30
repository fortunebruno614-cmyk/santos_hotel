# Santo Hotel mobile API smoke test.
# Exercises the same endpoints the Flutter app uses: catalogue, availability,
# quote, guest login, checkout, reservation detail, payment, cancellation.
# Creates one future test reservation in the development database and cancels it.
param(
  [string]$BaseUrl = "http://127.0.0.1:3000",
  [string]$Email = "guest@santohotel.test",
  [string]$Password = "Guest123!"
)

$ErrorActionPreference = "Stop"
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession

function Post-Json($Path, $Body, $UseSession = $true) {
  $params = @{
    Uri         = "$BaseUrl$Path"
    Method      = "POST"
    ContentType = "application/json"
    Body        = ($Body | ConvertTo-Json -Depth 10)
    TimeoutSec  = 60
  }
  if ($UseSession) { $params.WebSession = $session }
  Invoke-RestMethod @params
}

Write-Host "1. Health"
$health = Invoke-RestMethod "$BaseUrl/api/mobile/health" -TimeoutSec 30
if (-not $health.ok) { throw "health check failed" }

Write-Host "2. Catalogue"
$catalog = Invoke-RestMethod "$BaseUrl/api/mobile/catalog" -TimeoutSec 30
if ($catalog.rooms.Count -lt 1) { throw "no room types in catalogue" }

Write-Host "3. Availability"
$checkIn = "2027-03-10"
$checkOut = "2027-03-12"
$avail = Invoke-RestMethod "$BaseUrl/api/public/availability?checkIn=$checkIn&checkOut=$checkOut&adults=2&children=0" -TimeoutSec 30
if (-not $avail.hasAvailability) { throw "no availability for test dates" }
$room = $avail.roomTypes[0].availableRooms[0]
$roomId = $room.id

Write-Host "4. Quote"
$quote = Invoke-RestMethod "$BaseUrl/api/public/quote?checkIn=$checkIn&checkOut=$checkOut&adults=2&children=0&rooms=$roomId" -TimeoutSec 30
if (-not $quote.breakdown.total) { throw "quote missing total" }

Write-Host "5. Guest login"
$login = Post-Json "/api/auth/login" @{ email = $Email; password = $Password; kind = "guest" }
if ($login.role -ne "GUEST") { throw "guest login did not return GUEST" }
$me = Invoke-RestMethod "$BaseUrl/api/auth/me" -WebSession $session -TimeoutSec 30
if (-not $me.user.email) { throw "profile missing" }

Write-Host "6. Checkout"
$checkout = Post-Json "/api/public/checkout" @{
  hotelId         = $catalog.hotel.id
  checkIn         = $checkIn
  checkOut        = $checkOut
  adults          = 2
  children        = 0
  roomIds         = @($roomId)
  guest           = @{
    firstName = "Mobile"
    lastName  = "Smoke"
    email     = "mobile-smoke@santohotel.test"
    phone     = "+2348000000000"
    idType    = "Passport"
    idNumber  = "SMOKE-001"
  }
  notes           = "Automated mobile API smoke test - safe to cancel."
  expectedTotal   = $quote.breakdown.total
}
$reference = $checkout.booking.bookingReference
$bookingId = $checkout.booking.id
if (-not $reference) { throw "checkout did not return a reference" }
Write-Host "   created $reference"

Write-Host "7. Reservation detail (claim cookie)"
$detail = Invoke-RestMethod "$BaseUrl/api/mobile/bookings/$reference" -WebSession $session -TimeoutSec 30
if ($detail.booking.bookingReference -ne $reference) { throw "detail mismatch" }
if ($detail.booking.breakdown.total -ne $quote.breakdown.total) { throw "price drift" }

Write-Host "8. Initiate payment"
$init = Post-Json "/api/public/payments/initiate" @{ bookingId = $bookingId }
if (-not $init.checkoutPath) { throw "no checkout path" }

Write-Host "9. Complete mock payment"
Post-Json "/api/public/payments/mock/complete" @{ bookingId = $bookingId; outcome = "succeeded" } | Out-Null
$paid = Invoke-RestMethod "$BaseUrl/api/mobile/bookings/$reference" -WebSession $session -TimeoutSec 30
if ($paid.booking.paymentStatus -ne "PAID") { throw "payment did not settle (got $($paid.booking.paymentStatus))" }

Write-Host "10. Cancel via guest account"
Post-Json "/api/account/bookings/$bookingId/cancel" @{} | Out-Null
$cancelled = Invoke-RestMethod "$BaseUrl/api/mobile/bookings/$reference" -WebSession $session -TimeoutSec 30
if ($cancelled.booking.bookingStatus -ne "CANCELLED") { throw "cancellation did not apply" }

Write-Host ""
Write-Host "PASS: mobile API flow completed for $reference (cancelled)."
