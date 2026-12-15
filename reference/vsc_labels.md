# Label Schemes

Label values and names used by `vascimagR`.

## Usage

``` r
vsc_labels(scheme = c("vascimagR", "phantom", "anatomy"))
```

## Arguments

- scheme:

  Character. `"vascimagR"` (default), `"phantom"` or `"anatomy"`.

## Value

Tibble with `label` (integer), `name` (short name) and `description`
(`"anatomy"` also `group`, `colour` and `source`).

## Details

- `"vascimagR"`: vascular injury and bleeding classes of the example
  phantoms and of manual segmentations made for the package. 1 PSA
  (pseudoaneurysm or other contained vascular injury, e.g. an
  arteriovenous fistula), 2 flap (intimal flap or intraluminal
  thrombus), 3 IMH (intramural haematoma), 4 AE (active extravasation of
  contrast), 5 haematoma (organ, retroperitoneal, pelvic or periaortic
  haematoma), 6 HP (haemoperitoneum, free intraperitoneal blood), 7 clot
  (sentinel clot).

- `"phantom"`: structures of the synthetic phantoms
  ([`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)):
  1 aorta, 2 carotid artery, 3 portal and splenic vein, 4 spleen, 5
  liver, 6 left kidney, 7 vertebra, 8 straight tube, 9 curved tube.

- `"anatomy"`: the vessels and landmarks of the real anatomy example
  ([`vsc_example()`](https://cttir.github.io/vascimagR/reference/vsc_example.md)
  `"vessel_anatomy"`), built from TotalSegmentator masks; column
  `source` names the masks each label is built from, `group` the
  structure group and `colour` a display colour.

Segmentations from other tools use their own values: pass a matching
tibble with columns `label` and `name` instead.

## Examples

``` r
vsc_labels()
#> # A tibble: 7 × 3
#>   label name      description                                             
#>   <int> <chr>     <chr>                                                   
#> 1     1 PSA       Pseudoaneurysm or other contained vascular injury       
#> 2     2 flap      Intimal flap or intraluminal thrombus                   
#> 3     3 IMH       Intramural haematoma                                    
#> 4     4 AE        Active extravasation of contrast                        
#> 5     5 haematoma Haematoma (organ, retroperitoneal, pelvic or periaortic)
#> 6     6 HP        Haemoperitoneum (free intraperitoneal blood)            
#> 7     7 clot      Sentinel clot                                           
vsc_labels("phantom")
#> # A tibble: 9 × 3
#>   label name          description                       
#>   <int> <chr>         <chr>                             
#> 1     1 aorta         Aorta (lumen)                     
#> 2     2 carotid       Carotid artery (lumen)            
#> 3     3 portal vein   Portal and splenic vein (lumen)   
#> 4     4 spleen        Spleen                            
#> 5     5 liver         Liver                             
#> 6     6 kidney L      Left kidney                       
#> 7     7 vertebra      Vertebra                          
#> 8     8 straight tube Straight test tube of known radius
#> 9     9 curved tube   Curved test tube of known radius  
vsc_labels("anatomy")
#> # A tibble: 14 × 6
#>    label name                  description                 group  colour  source
#>    <int> <chr>                 <chr>                       <chr>  <chr>   <chr> 
#>  1     1 aorta                 Aorta                       artery #C8463C aorta 
#>  2     2 brachiocephalic trunk Brachiocephalic trunk       artery #D9604A brach…
#>  3     3 subclavian R          Right subclavian artery     artery #E07A5F subcl…
#>  4     4 subclavian L          Left subclavian artery      artery #E07A5F subcl…
#>  5     5 common carotid R      Right common carotid artery artery #E8927C commo…
#>  6     6 common carotid L      Left common carotid artery  artery #E8927C commo…
#>  7     7 common iliac artery R Right common iliac artery   artery #D9604A iliac…
#>  8     8 common iliac artery L Left common iliac artery    artery #D9604A iliac…
#>  9     9 IVC                   Inferior vena cava          vein   #4A6FA5 infer…
#> 10    10 portal vein           Portal and splenic vein     vein   #6C8EBF porta…
#> 11    11 heart                 Heart                       heart  #B03A48 heart 
#> 12    12 kidney R              Right kidney                kidney #C9A27E kidne…
#> 13    13 kidney L              Left kidney                 kidney #C9A27E kidne…
#> 14    14 spine                 Vertebrae                   spine  #E6DAC0 verte…
```
