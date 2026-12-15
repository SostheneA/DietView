# DietView

<div class="dv-front">
<div class="dv-cover">
<div class="dv-heading">
<h1>DietView</h1>
<p>Predator diet analysis in R</p>
<a href="articles/getting-started.html">Get started</a> &nbsp; · &nbsp; <a href="articles/stomach-content-case-studies.html">Case studies</a>
</div>
<a class="dv-wheel" href="portal/cod.html" aria-label="Explore Atlantic cod diet by prey mass in an interactive sunburst"><img src="portal/cod-diet.svg" alt="Atlantic cod diet by wet mass. Chordata account for 50.3% and Arthropoda for 40.8%." width="600" height="600"></a>
</div>
<div class="dv-body">
<div class="dv-story">
<p>DietView is an open-source R package for studying what predators eat. Use it to describe prey composition, compare diets and see how your results change when you group prey by family or species.</p>
<h2>Where to begin</h2>
<p>Follow a <a href="articles/getting-started.html">first analysis</a> using fish collected in the southern Gulf of St. Lawrence. You can also <a href="articles/explore-diets.html">explore diets in a dashboard</a> before opening R.</p>
<p>Working with seal scats, DNA detections or estimates from a mixing model? Choose the <a href="articles/stomach-content-case-studies.html">case study</a> closest to your data.</p>
</div>
<div class="dv-links">
<h2>Using DietView</h2>
<a href="https://sosthenea.github.io/DietView/">Stable R package</a>
<a href="reference/index.html">Function reference</a>
<a href="articles/index.html">Guides and tutorials</a>
<a href="articles/training.html">Course materials</a>
<a href="authors.html#citation">Cite DietView</a>
<a href="news/index.html">Release notes</a>
<a href="https://github.com/SostheneA/DietView/issues">Ask a question</a>
</div>
</div>
<details class="dv-install"><summary>Install the development version</summary>
<pre><code>if (!requireNamespace("pak", quietly = TRUE)) install.packages("pak")
pak::pak("SostheneA/DietView@DietView_dev")</code></pre>
</details>
<div class="dv-reading">
<h2>Methods and further reading</h2>
<p>Which prey matters most? In the <a href="reference/sgsl_diet.html">Gulf of St. Lawrence survey</a>, researchers found mysid shrimp in 941 cod stomachs and Atlantic herring in just 31. Yet the herring accounted for more than three times as much prey mass. The <a href="articles/diet-metrics.html">guide to diet measures</a> explains how to choose between occurrence and mass.</p>
<p>For DNA data, see <a href="https://doi.org/10.1111/mec.14734">Deagle et al. (2019)</a> on interpreting read counts and the <a href="articles/case-study-redfish-methods.html">redfish study</a> comparing DNA and visual identification. For other methods, check <a href="articles/reporting-by-data-type.html">which measures your data support</a>.</p>
<p>To verify a calculation, follow the <a href="articles/stomach-content-validation.html">ICES benchmark</a>. When reporting your analysis, cite the original data and <a href="authors.html#citation">the version of DietView you used</a>.</p>
</div>
</div>
