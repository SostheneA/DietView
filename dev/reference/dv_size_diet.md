# Diet by predator size class

How the diet of a predator changes as it grows: the diet composition at
one rank in each size class, as a table or as stacked bars (one bar per
size class, one panel per predator). Use length bins made with
[`cut()`](https://rdrr.io/r/base/cut.html), the maturity classes of the
data, or any other size covariate.

## Usage

``` r
dv_size_diet(
  prep,
  size,
  rank = "class",
  currency = c("weight", "records", "number"),
  top = 8,
  include_na = TRUE,
  plot = TRUE,
  colors = NULL
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- size:

  The size column, for example `"size_bin"` or `"size_class"`.

- rank:

  The rank of the prey (one of `prep$ranks`, e.g. `"family"`;
  case-insensitive).

- currency:

  `"weight"`, `"records"` or `"number"`. Default: weight if the spec has
  it, otherwise counts, otherwise records.

- top:

  Number of prey kept in the figure (default 8).

- include_na:

  Keep the unidentified material as an `"NA"` prey.

- plot:

  `TRUE` (default) for a plotly figure, `FALSE` for the table.

- colors:

  Optional label-keyed palette (as from
  [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)).
  Default:
  [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)
  of every taxon label of `prep`, the colors of the sunburst and the
  dashboard; when two of the prey drawn would share a color, the smaller
  one takes a free color. A palette given here is used as is.

## Value

With `plot = FALSE`, the long table of
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
with `by = size`, the size column as a factor in size order. With
`plot = TRUE`, a plotly figure.

## Details

Size classes are ordered by their factor levels, or else by the first
number of their label (`"[5, 10)"` before `"[10, 20)"`). The figure
keeps the `top` prey with the largest share over all bars and lumps the
others into `"Other prey"` (gray); unidentified material stays a white
`"NA"` segment, so each bar sums to 100. Each bar is labeled with its
number of stomachs: read classes with few stomachs with care.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
cod <- dat[dat$predator_common == "Atlantic cod", ]
cod$size_bin <- cut(cod$length_cm, c(0, 10, 20, 30, 40, 50, 60, 70, 100), right = FALSE)
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = "size_bin")
prep <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
tb <- dv_size_diet(prep, size = "size_bin", rank = "class", plot = FALSE)
head(tb[, c("size_bin", "taxon", "n_total", "pct_weight")])
#>   size_bin        taxon n_total   pct_weight
#> 1   [0,10) Malacostraca     127 81.002612388
#> 2   [0,10)     Copepoda     127  9.679456227
#> 3   [0,10)           NA     127  8.244499746
#> 4   [0,10)    Teleostei     127  0.621525585
#> 5   [0,10)   Polychaeta     127  0.450667954
#> 6   [0,10)     Bivalvia     127  0.001238099
dv_size_diet(prep, size = "size_bin", rank = "order")

{"x":{"visdat":{"215662b95b7d":["function () ","plotlyVisDat"]},"cur_data":"215662b95b7d","attrs":{"215662b95b7d":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.11747575194282789,0.12123219718371417,0.58553682492198156,9.6451979009569691,3.3373692684054217,0],"name":"Pleuronectiformes","legendgroup":"Pleuronectiformes","showlegend":true,"marker":{"color":"#2ca02c","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.1":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[6.6324951404623054,0,3.4851542420821295,4.8887429518403698,3.4269969483243243,2.0076344906732833,0.17435500473074547,0],"name":"Euphausiacea","legendgroup":"Euphausiacea","showlegend":true,"marker":{"color":"#f7b6d2","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.2":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.25904627809922631,0,0.017731291598551416,0.51098190818703648,0,24.449680998437312],"name":"Gadiformes","legendgroup":"Gadiformes","showlegend":true,"marker":{"color":"#aec7e8","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.3":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[10.46564894947319,6.5212404418011891,12.012324487992364,6.7692415536051707,2.6154473653475985,0.7903364664121304,0.046532724835997838,0],"name":"Amphipoda","legendgroup":"Amphipoda","showlegend":true,"marker":{"color":"#9467bd","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.4":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,10.705607476635516,12.991366328435999,10.455244808586638,12.818481954426726,7.4957803559948903,11.247394257114754,0],"name":"Perciformes","legendgroup":"Perciformes","showlegend":true,"marker":{"color":"#dbdb8d","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.5":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[48.663472371825826,7.2315208156329653,10.654963942455925,7.5125645501785066,7.3351755728546202,2.3984787176881825,0.36935452276719166,0.065027933075675712],"name":"Mysida","legendgroup":"Mysida","showlegend":true,"marker":{"color":"#9edae5","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.6":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.42932406943077217,1.4349141332331481,10.158830518240279,27.504252620491883,48.920833857295399,22.088386281674367],"name":"Clupeiformes","legendgroup":"Clupeiformes","showlegend":true,"marker":{"color":"#1f77b4","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.7":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[13.927373125827977,48.897196261682247,31.120988284613407,39.214741668173609,33.527912249650264,24.967364523675048,9.3031973184885306,20.14643441296025],"name":"Decapoda","legendgroup":"Decapoda","showlegend":true,"marker":{"color":"#c7c7c7","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.8":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0.65990664735232563,0.4702633814783348,3.6858305452747344,3.34458941755461,8.1829077694169179,5.814027046940657,12.780442033158765,3.7650796575058552],"name":"Other prey","legendgroup":"Other prey","showlegend":true,"marker":{"color":"#BDBDBD","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true},"215662b95b7d.9":{"alpha_stroke":1,"sizes":[10,100],"spans":[1,20],"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[19.651103765058377,26.174171622769755,25.243526069672622,26.258728719644235,21.330979505218728,18.865945968979915,13.820521013203194,29.485390716346547],"name":"NA","legendgroup":"NA","showlegend":true,"marker":{"color":"#FFFFFF","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":"NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","inherit":true}},"layout":{"margin":{"b":40,"l":60,"t":25,"r":10},"barmode":"stack","xaxis":{"domain":[0,1],"automargin":true,"title":{"text":"Atlantic cod - size_bin"},"categoryorder":"array","categoryarray":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"type":"category"},"yaxis":{"domain":[0,1],"automargin":true,"title":{"text":"Share of prey weight (%)"},"range":[0,100]},"legend":{"traceorder":"reversed"},"title":{"text":"Diet by size_bin at order level"},"hovermode":"closest","showlegend":true},"source":"A","config":{"modeBarButtonsToAdd":["hoverclosest","hovercompare"],"showSendToCloud":false},"data":[{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.11747575194282789,0.12123219718371417,0.58553682492198156,9.6451979009569691,3.3373692684054217,0],"name":"Pleuronectiformes","legendgroup":"Pleuronectiformes","showlegend":true,"marker":{"color":"#2ca02c","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Pleuronectiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(31,119,180,1)"},"error_x":{"color":"rgba(31,119,180,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[6.6324951404623054,0,3.4851542420821295,4.8887429518403698,3.4269969483243243,2.0076344906732833,0.17435500473074547,0],"name":"Euphausiacea","legendgroup":"Euphausiacea","showlegend":true,"marker":{"color":"#f7b6d2","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>","Euphausiacea: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(255,127,14,1)"},"error_x":{"color":"rgba(255,127,14,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.25904627809922631,0,0.017731291598551416,0.51098190818703648,0,24.449680998437312],"name":"Gadiformes","legendgroup":"Gadiformes","showlegend":true,"marker":{"color":"#aec7e8","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Gadiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(44,160,44,1)"},"error_x":{"color":"rgba(44,160,44,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[10.46564894947319,6.5212404418011891,12.012324487992364,6.7692415536051707,2.6154473653475985,0.7903364664121304,0.046532724835997838,0],"name":"Amphipoda","legendgroup":"Amphipoda","showlegend":true,"marker":{"color":"#9467bd","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Amphipoda: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(214,39,40,1)"},"error_x":{"color":"rgba(214,39,40,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,10.705607476635516,12.991366328435999,10.455244808586638,12.818481954426726,7.4957803559948903,11.247394257114754,0],"name":"Perciformes","legendgroup":"Perciformes","showlegend":true,"marker":{"color":"#dbdb8d","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Perciformes: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(148,103,189,1)"},"error_x":{"color":"rgba(148,103,189,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[48.663472371825826,7.2315208156329653,10.654963942455925,7.5125645501785066,7.3351755728546202,2.3984787176881825,0.36935452276719166,0.065027933075675712],"name":"Mysida","legendgroup":"Mysida","showlegend":true,"marker":{"color":"#9edae5","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>","Mysida: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(140,86,75,1)"},"error_x":{"color":"rgba(140,86,75,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0,0,0.42932406943077217,1.4349141332331481,10.158830518240279,27.504252620491883,48.920833857295399,22.088386281674367],"name":"Clupeiformes","legendgroup":"Clupeiformes","showlegend":true,"marker":{"color":"#1f77b4","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>","Clupeiformes: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(227,119,194,1)"},"error_x":{"color":"rgba(227,119,194,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[13.927373125827977,48.897196261682247,31.120988284613407,39.214741668173609,33.527912249650264,24.967364523675048,9.3031973184885306,20.14643441296025],"name":"Decapoda","legendgroup":"Decapoda","showlegend":true,"marker":{"color":"#c7c7c7","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>","Decapoda: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(127,127,127,1)"},"error_x":{"color":"rgba(127,127,127,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[0.65990664735232563,0.4702633814783348,3.6858305452747344,3.34458941755461,8.1829077694169179,5.814027046940657,12.780442033158765,3.7650796575058552],"name":"Other prey","legendgroup":"Other prey","showlegend":true,"marker":{"color":"#BDBDBD","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>","Other prey: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(188,189,34,1)"},"error_x":{"color":"rgba(188,189,34,1)"},"xaxis":"x","yaxis":"y","frame":null},{"type":"bar","x":["[0,10)<br>n=127","[10,20)<br>n=68","[20,30)<br>n=477","[30,40)<br>n=617","[40,50)<br>n=842","[50,60)<br>n=333","[60,70)<br>n=47","[70,100)<br>n=12"],"y":[19.651103765058377,26.174171622769755,25.243526069672622,26.258728719644235,21.330979505218728,18.865945968979915,13.820521013203194,29.485390716346547],"name":"NA","legendgroup":"NA","showlegend":true,"marker":{"color":"#FFFFFF","line":{"color":"#8C8C8C","width":0.5}},"hovertemplate":["NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>","NA: %{y:.1f}%<extra>Atlantic cod<\/extra>"],"error_y":{"color":"rgba(23,190,207,1)"},"error_x":{"color":"rgba(23,190,207,1)"},"xaxis":"x","yaxis":"y","frame":null}],"highlight":{"on":"plotly_click","persistent":false,"dynamic":false,"selectize":false,"opacityDim":0.20000000000000001,"selected":{"opacity":1},"debounce":0},"shinyEvents":["plotly_hover","plotly_click","plotly_selected","plotly_relayout","plotly_brushed","plotly_brushing","plotly_clickannotation","plotly_doubleclick","plotly_deselect","plotly_afterplot","plotly_sunburstclick"],"base_url":"https://plot.ly"},"evals":[],"jsHooks":[]}
```
