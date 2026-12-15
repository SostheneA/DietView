# DietView

<div class="dv-intro">
<h1>DietView</h1>
<p>DietView is an open-source R package for studying what predators eat. You can use it to describe a diet, compare predators and see how much of the picture changes when you group prey by family instead of species.</p>

<h2>What can you learn from a diet sample?</h2>
<ol>
<li><strong>Which prey are most common?</strong> A prey species may turn up in many stomachs yet account for little of the total mass. Compare both measures in the <a href="articles/stomach-content-analysis.html">stomach content study</a>.</li>
<li><strong>How similar are two diets?</strong> Choose a taxonomic rank and a measure that both groups share, then <a href="reference/dv_overlap.html">calculate diet overlap</a>.</li>
<li><strong>What does each method pick up?</strong> See what researchers found when they examined the same <a href="articles/case-study-redfish-methods.html">redfish stomachs by eye and with DNA metabarcoding</a>.</li>
</ol>
<p>The <a href="articles/stomach-content-case-studies.html">six case studies</a> also cover prey remains and diet estimates from stable isotope and fatty acid models. The <a href="articles/reporting-by-data-type.html">guide to measurements</a> explains which comparisons each data type supports.</p>

<h2>Getting started</h2>
<details><summary>Install the development version in R</summary>
<pre><code>if (!requireNamespace("pak", quietly = TRUE)) install.packages("pak")
pak::pak("SostheneA/DietView@DietView_dev")</code></pre>
</details>
<p>Try <a href="articles/getting-started.html">your first analysis</a> with stomach records from the southern Gulf of St. Lawrence or explore the <a href="articles/explore-diets.html">interactive dashboards</a> without opening R. For hands-on practice, the <a href="articles/training.html">DietView course</a> includes exercises and worked solutions.</p>

<h2>Using DietView in your research</h2>
<p>Read about the <a href="articles/science.html">methods and validation</a> and <a href="authors.html#citation">cite the version you used</a>. If a result looks wrong, please <a href="https://github.com/SostheneA/DietView/issues">open an issue on GitHub</a> with a small example we can run.</p>
</div>
