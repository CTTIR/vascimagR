# Vascular Imaging Datasets for Research and Teaching

A catalogue of open and restricted imaging datasets that are useful for
developing, validating and teaching the analysis of traumatic vascular
injuries: trauma CT with injury labels, normal-anatomy CT with vessel
masks, aortic CT angiography (including dissection sets with true and
false lumen), intracranial CT angiography, digital subtraction
angiography, multiphase CT with aorta and portal vein masks, and
coronary and pulmonary sets for testing vessel geometry. It records for
each dataset the modality, size, labels, clinical variables, how to get
access and the licence.

## Usage

``` r
vsc_datasets(modality = NULL, open_only = FALSE)
```

## Arguments

- modality:

  Character or `NULL`. Keep datasets whose `modality` contains this text
  (case-insensitive), e.g. `"CT"` or `"angiography"`.

- open_only:

  Logical. Keep only datasets that can be downloaded without
  registration. Default `FALSE`.

## Value

Tibble with columns `id`, `name`, `modality`, `n`, `labels`, `clinical`,
`access`, `licence`, `use_academic`, `redistributable`, `url`, `doi`,
`download_url`, `download_size_mb` and `notes`.

## Details

Two gaps shape what the package can validate (December 2026): no public
dataset holds voxel masks of traumatic active extravasation,
pseudoaneurysm, haemoperitoneum or pelvic haematoma (the RSNA 2023
abdominal trauma set has slice-level extravasation labels only), and no
public imaging set of blunt thoracic aortic injury, blunt
cerebrovascular injury or extremity arterial injury exists. Vessel
geometry is therefore checked on normal anatomy and dissection sets, and
the synthetic phantoms of the package
([`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md))
carry known injuries for teaching.

Two columns help to decide what a dataset can be used for:
`use_academic` (research and teaching at an academic institution is
allowed, possibly after registration or an agreement) and
`redistributable` (the licence allows sharing copies, e.g. in course
material; `TRUE` only for CC0 and CC BY). Non-commercial sets (e.g.
RSNA, AVT, TopCoW) are for validation and teaching only. Always read the
licence on the dataset's page: the catalogue summarises it as of
December 2026.

## See also

[`download_dataset()`](https://cttir.github.io/vascimagR/reference/download_dataset.md)

## Examples

``` r
vsc_datasets()
#> # A tibble: 29 × 15
#>    id           name  modality n     labels clinical access licence use_academic
#>    <chr>        <chr> <chr>    <chr> <chr>  <chr>    <chr>  <chr>   <lgl>       
#>  1 rsna-atd     RSNA… CT abdo… 4,27… patie… series … accou… compet… TRUE        
#>  2 rsna-ratic   RSNA… CT abdo… 4,27… as RS… none     reque… RSNA r… TRUE        
#>  3 totalseg-v3  Tota… CT (NIf… 1,93… 117 s… age, se… open   CC BY … TRUE        
#>  4 totalseg-v2… Tota… CT (NIf… 102 … 117 s… age, se… open   CC BY … TRUE        
#>  5 abdomenatla… Abdo… CT (NIf… > 9,… aorta… none     accou… CC BY-… TRUE        
#>  6 amos22       AMOS… CT and … 600 … aorta… none     open   CC BY … TRUE        
#>  7 msd-task08   Medi… CT (NIf… 443 … hepat… none     open   CC BY-… TRUE        
#>  8 ircadb-01    3D-I… CT (DIC… 20 s… liver… none     open   CC BY-… TRUE        
#>  9 kipa22       KiPA… CT angi… 130 … kidne… none     regis… unknown TRUE        
#> 10 flare22      FLAR… CT (NIf… 50 l… aorta… none     regis… not st… TRUE        
#> # ℹ 19 more rows
#> # ℹ 6 more variables: redistributable <lgl>, url <chr>, doi <chr>,
#> #   download_url <chr>, download_size_mb <dbl>, notes <chr>
vsc_datasets(modality = "angiography")[, c("id", "n", "licence")]
#> # A tibble: 17 × 3
#>    id         n                                         licence                 
#>    <chr>      <chr>                                     <chr>                   
#>  1 kipa22     130 scans (100 released)                  unknown                 
#>  2 avt        56 scans (KiTS 20, RIDER 18, Dongyang 18) as the source collectio…
#>  3 aortaseg24 50 training scans                         data use agreement, non…
#>  4 imagetbad  100 scans                                 CC BY-NC 4.0            
#>  5 imagetaad  120 scans                                 CC BY-NC 4.0            
#>  6 graz-tbad  40 scans                                  unknown (figshare licen…
#>  7 topcow     125 patients (250 scans)                  open use with attributi…
#>  8 topbrain   25 patients                               as TopCoW               
#>  9 cada       109 scans                                 unknown                 
#> 10 dias       120 sequences / 60 patients               CC BY 4.0               
#> 11 dsca       224 sequences / 58 patients               CC BY 4.0 tag but restr…
#> 12 arcade     2,400+ images                             CC0                     
#> 13 imagecas   ~1,000 scans                              CC BY-NC 4.0            
#> 14 imagecas-x 800 cases                                 CC BY 4.0 (labels; imag…
#> 15 asoca      40 scans                                  UK Data Service End Use…
#> 16 parse2022  100 + 30 scans                            unknown                 
#> 17 hipas      not checked                               MIT                     
vsc_datasets(open_only = TRUE)$id
#>  [1] "totalseg-v3"       "totalseg-v2-small" "amos22"           
#>  [4] "msd-task08"        "ircadb-01"         "idc-hcc-tace-seg" 
#>  [7] "idc-c4kc-kits"     "avt"               "graz-tbad"        
#> [10] "vmr"               "topcow"            "topbrain"         
#> [13] "dias"              "arcade"            "imagecas-x"       
#> [16] "hipas"            
```
