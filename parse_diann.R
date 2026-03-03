library(readr)
library(dplyr)
library(DBI)

# Usage: Rscript parse_diann.R <raw_file_path> <results_dir>
#   raw_file_path  - full path to the .raw file (used for date/size metadata)
#   results_dir    - directory containing DIA-NN output (report.tsv, report.pg_matrix.tsv)

args <- commandArgs(trailingOnly = TRUE)
raw_file  <- args[1]
out_dir   <- args[2]
db_path   <- Sys.getenv("DB_PATH")

filename  <- basename(raw_file)
file_date <- file.mtime(raw_file)
filesize  <- file.size(raw_file) / 1e6

# ── Protein-level results (report.pg_matrix.tsv) ─────────────────────────────
# report.pg_matrix.tsv has one row per protein group; columns are sample LFQ values.
pg_matrix_path <- file.path(out_dir, "report.pg_matrix.tsv")
pg <- read_tsv(pg_matrix_path, show_col_types = FALSE)

# Identify annotation columns vs. sample columns
annotation_cols <- c("Protein.Group", "Protein.Ids", "Protein.Names", "Genes",
                     "First.Protein.Description")
annotation_cols <- intersect(annotation_cols, colnames(pg))

diann_protein <- pg %>%
  select(all_of(annotation_cols)) %>%
  mutate(Filename = filename, Date = as.character(file_date)) %>%
  relocate(Filename, Date)

# ── Peptide-level results (report.tsv) ────────────────────────────────────────
report_path <- file.path(out_dir, "report.tsv")
report <- read_tsv(report_path, show_col_types = FALSE)

keep_cols <- c("Stripped.Sequence", "Modified.Sequence", "Precursor.Charge",
               "Q.Value", "Global.Q.Value", "Protein.Q.Value",
               "Precursor.Quantity", "Precursor.Normalised")
keep_cols <- intersect(keep_cols, colnames(report))

diann_peptide <- report %>%
  select(all_of(keep_cols)) %>%
  distinct() %>%
  mutate(Filename = filename, Date = as.character(file_date)) %>%
  relocate(Filename, Date)

# ── File size record ──────────────────────────────────────────────────────────
filesize_row <- data.frame(
  Filename    = filename,
  Date        = as.character(file_date),
  Filesize_mb = filesize
)

# ── Write to SQLite ───────────────────────────────────────────────────────────
db <- dbConnect(RSQLite::SQLite(), db_path)

dbWriteTable(db, "diann_protein", diann_protein, append = TRUE)
dbWriteTable(db, "diann_peptide", diann_peptide, append = TRUE)
dbWriteTable(db, "filesize",      filesize_row,  append = TRUE)

dbDisconnect(db)

message("Inserted DIA-NN results for: ", filename)
