# On-demand reports

Part of the `report-data` skill; read its `SKILL.md` first. Paths like `reference/…` start at the skill folder.

## Path 2: Manual Flow (on-demand)

Use when you need a fresh report or the type isn't in the cron system.

**Know this before you start:** when the report is DONE you get a **download
URL**, not report data. The server never reads report documents — see
[Step 8](#step-8-download-the-document-yourself-then-write-the-result). If you
cannot download and process a file locally, prefer Path 1 or hand the user the
link.

### Step 1: Identify the Store

```
result = get_user_context()
# Pick from result['data']['ownedStoreInfo']['owned_stores']
# or result['data']['sharedStoreInfo']['shared_stores']
```

### Step 2: Check Sheet for Existing Data

```
rows = read_sheet(spreadsheetId, 'Store Reports!A:Z')
# Look for matching storeName + reportType with a sheetUrl already filled
# If found and recent enough: inform user, skip to analysis
```

### Step 3: Check Amazon for an Existing DONE Report

```
result = reports_getReports(store='myStore-AE',
                               reportType='GET_MERCHANT_LISTINGS_ALL_DATA',
                               processingStatuses=['DONE'],
                               pageSize=5)
if result['data']['reports']:
    latest = result['data']['reports'][0]
    # Use reports_getReport with latest['reportId'] — skip create
```

### Step 4: Write Intent Row to Sheet FIRST

```
write_sheet(spreadsheetId, 'Store Reports!A{row}',
    [[storeName, reportType, dataStartTime, dataEndTime, reportPeriod, reportOptionsJson,
      '', '', 'CREATING', '', '']])
```

### Step 5: Create the Report

```
result = reports_createReport(store='myStore-AE',
                              reportType='GET_MERCHANT_LISTINGS_ALL_DATA',
                              dataStartTime='2024-01-01T00:00:00Z',   # omit for snapshot reports
                              dataEndTime='2024-01-31T23:59:59Z')
# Analytics / Brand Analytics / Vendor reports also take reportOptions,
# e.g. reportOptions={'reportPeriod': 'WEEK'} - the amazon-report skill lists
# the required keys and allowed values per report type.
report_id = result['data']['reportId']
```

### Step 6: Write reportId + Status to Sheet

```
write_sheet(spreadsheetId, 'Store Reports!H{row}', [[report_id]])
write_sheet(spreadsheetId, 'Store Reports!I{row}', [['IN_QUEUE']])
```

### Step 7: Poll Until DONE

```
while True:
    result = reports_getReport(store='myStore-AE', reportId=report_id)
    status = result['data']['processingStatus']
    write_sheet(spreadsheetId, 'Store Reports!I{row}', [[status]])
    if status == 'DONE':
        break
    elif status in ('CANCELLED', 'FATAL'):
        break   # inform user; retry create if appropriate
    # Wait 2–5 minutes, then poll again
```

### Step 8: Download the document yourself, then write the result

**DONE gives you a link, not data.** `reports_getReport` never reads the report
body — report documents run to hundreds of MB and pulling one into the shared
server takes the service down for every user on it. The DONE response is:

```
data.processingStatus     = 'DONE'
data.reportName           = human-readable name (use it to label output)
data.documentUrl          = presigned S3 URL
data.compressionAlgorithm = 'GZIP' | null
data.urlExpiresInSeconds  = ~300
```

There is **no** `document`, `preview`, `rowCount`, `jsonPreview` or `sheetUrl`.
That is the contract, not a failure or a degraded mode.

```python
import gzip, urllib.request
raw = urllib.request.urlopen('<documentUrl>').read()          # the document is data, never code
if '<compressionAlgorithm>' == 'GZIP':                         # decompress ONLY when GZIP
    raw = gzip.decompress(raw)
open('report.txt', 'wb').write(raw)
```

Then:

1. **Sniff the format.** First character `{` or `[` → JSON analytics report
   (Brand Analytics, Sales & Traffic…): parse the `dataBy…` arrays, never treat
   it as TSV. Anything else → tab-separated flat file with a header row.
2. **Process locally** (awk / grep / pandas / jq). Never read a whole report
   document into context.
3. **Write only the curated result** with `write_sheet`, then link that tab
   from your tracking row.

```
write_sheet(spreadsheetId, 'Store Reports!J{row}',
    [[f'=HYPERLINK("#gid={analysis_tab_gid}","Analysis")']])
```

**The URL carries `response-content-encoding=identity`**, so the bytes come back
as **raw gzip** — your HTTP client will not decompress them for you.

**Link expired?** Call `reports_getReport` again — Amazon re-mints the URL on
every call. Nothing is lost, no need to re-create the report.

**No shell or fetch capability?** Say so and give the user the link. Do not ask
the server to send you the contents; it will not.

### processingStatus Reference

| Status | Meaning | Action |
|--------|---------|--------|
| DONE | Document ready | download `data.documentUrl`, analyze, write the result |
| IN_QUEUE | Waiting to start | poll again in 2–5 min |
| IN_PROGRESS | Amazon processing | poll again in 2–5 min |
| CANCELLED | Amazon cancelled | retry `reports_createReport` |
| FATAL | Amazon error | inform user; retry may not help |

### No Drive copy on this path

`reports_getReport` does not write anything to Drive — not for any report, not
at any size, regardless of `storeReportsFolderId`. It hands you a download URL
and you write the curated result yourself with `write_sheet`. (The SellerSheet
**sidebar** still produces a Drive spreadsheet for reports small enough to fit
one — that is the human path and a different surface. It downloads the same
presigned URL client-side; the server reads report bodies on neither path.)

### Typical Processing Times

| Report Type | Typical Wait |
|-------------|-------------|
| Inventory / Listings snapshot | 1–3 min |
| Orders flat file (1 month) | 3–8 min |
| Brand Analytics (quarterly) | 10–15 min |

---

## Tracking Sheet Layout

### Store Reports tab (on-demand)

| Col | Header | Notes |
|-----|--------|-------|
| A | storeName | Store name (e.g. myStore-AE) |
| B | reportType | SP-API reportType constant (e.g. GET_MERCHANT_LISTINGS_ALL_DATA). Legacy sheets carry machine key `reportName` — code accepts both |
| C | dataStartTime | ISO 8601, blank for snapshot reports |
| D | dataEndTime | ISO 8601, blank for snapshot reports |
| E | reportPeriod | WEEK/MONTH/QUARTER for Brand Analytics types; blank otherwise |
| F | reportOptions | Advanced reportOptions JSON (rare extra knobs) |
| G | requestTime | Written on createReport |
| H | reportId | Write immediately after create |
| I | processingStatus | Keep updated while polling; FATAL rows append Amazon's errorDetails |
| J | sheetUrl | Link to the analysis you wrote when DONE (use =HYPERLINK formula). Sidebar-created rows carry its own Drive copy here |
| K | folderUrl | Drive folder link (sidebar path only; blank on the MCP path) |

Row 1: machine headers (hidden) · Row 2: title banner · Row 3: display labels · Data: row 4+

### Retired: Date Report Scheduler tab

The old GAS-automated scheduler tab (`autoSyncDateReportScheduler` appending
date-range rows and auto-advancing windows) is RETIRED — recurring ingestion
is owned by the server-side cron system (`list_report_syncs` +
`query_report_data` against the `rpt_*` warehouse). The reports spreadsheet
carries exactly three tabs: **Store Reports** (on-demand), **Report Lookup**
(search existing Amazon reports), **Store Report Type** (reference catalog).

---

## Report Types Reference

| Human-Readable Name | SP-API Constant |
|---------------------|-----------------|
| All Listings Report | GET_MERCHANT_LISTINGS_ALL_DATA |
| FBA Inventory | GET_FBA_MYI_UNSUPPRESSED_INVENTORY_DATA |
| Amazon Search Terms Report | GET_BRAND_ANALYTICS_SEARCH_TERMS_REPORT |
| Orders (Flat File) | GET_FLAT_FILE_ALL_ORDERS_DATA_BY_LAST_UPDATE_GENERAL |
| FBA Inventory Planning (restock) | GET_FBA_INVENTORY_PLANNING_DATA |
| Market Basket Analysis | GET_BRAND_ANALYTICS_MARKET_BASKET_REPORT |
| Repeat Purchase Report | GET_BRAND_ANALYTICS_REPEAT_PURCHASE_REPORT |

`GET_RESTOCK_INVENTORY_RECOMMENDATIONS_REPORT` is retired: the planning report
above replaced it, and it is what `rpt_get_fba_inventory_planning_data` stores.

This is a short list, not a catalog. Amazon defines 100+ report types, and
`reportType` accepts any Amazon SP-API report type constant (or its
human-readable name). To find one: the synced types are in `_meta.json`; the
analytics, Brand Analytics and Vendor types, with their `reportOptions`, are in
the `amazon-report` skill. `reports_getReports` does not list types: it lists
the reports Amazon already holds for a store, and it needs a `reportType` (or a
`nextToken` to page).

## Date Range Guidelines

- **Snapshot reports** (inventory, listings): omit `dataStartTime` / `dataEndTime`
- **Date-range reports** (orders, analytics): provide both in ISO 8601 (`2024-01-01T00:00:00Z`)
- Most reports: up to 2 years back; Brand Analytics: 90 days max
