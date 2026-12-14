# Převod metadat ASEP z DataCite do CCMM 2.0.0

V tomto repozitáři najdete deset původních XML exportů z ASEP a jejich převedené verze ve formátu CCMM 2.0.0. Pokud si chcete výsledky jen prohlédnout nebo stáhnout, můžete je otevřít přímo na GitHubu.

## Kde najdu výsledky

| Co hledáte | Kde to najdete |
| --- | --- |
| Původní XML exporty z ASEP | [examples/datacite](examples/datacite/) |
| Hotová XML ve formátu CCMM | [examples/ccmm](examples/ccmm/) |
| Pravidla převodu jednotlivých polí, například názvu, autora, DOI nebo licence | [Dokumentace mapování](docs/mapovani.md) |
| Výsledek kontroly každého záznamu | [Přehled ověření](docs/overeni.tsv) |

Původní a převedený soubor mají stejný název. Například [původní `example_08.xml`](examples/datacite/example_08.xml) odpovídá [převedenému `example_08.xml`](examples/ccmm/example_08.xml).

U tohoto příkladu uvádí původní XML rok publikace `2026`, ale datum vydání spadá do roku `2025`. Ve výstupu se používá rok `2025`, aby se shodoval s datem vydání. Původní hodnota `2026` je ve výstupu zachována v poznámce. Stejné pravidlo se uplatnilo u `example_09.xml`.

## Jak převod funguje

Soubor [`asep-to-ccmm.xsl`](asep-to-ccmm.xsl) převádí vstupní XML do struktury CCMM. Zpracuje export ASEP se jmenným prostorem `http://datacite.org/schema/kernel-4e` i vstup se standardním jmenným prostorem DataCite `http://datacite.org/schema/kernel-4`, pokud odpovídá používanému profilu ASEP.

Transformace čte dva soubory v adresáři `config`:

- [`vocabularies.xml`](config/vocabularies.xml) obsahuje mapování řízených hodnot, jako jsou jazyk, typ zdroje a přístupová práva.
- [`distributions.xml`](config/distributions.xml) obsahuje údaje o souborech ke stažení, které v samotných exportech chybí nebo nejsou dostatečně přesné. Patří sem přímé odkazy, velikosti v bajtech a informace o přístupu.

## Jak převod zopakovat

Příkazy spusťte ve složce, kde je `asep-to-ccmm.xsl`. Na Windows můžete použít Git Bash. Budete potřebovat Javu 11 nebo novější. Ověřená verze procesoru je [Saxon-HE 12.9](https://www.saxonica.com/download/java.xml).

Pokud Saxon ještě nemáte, stáhněte jej spolu s knihovnou XML Resolver do složky `build/tools`:

```bash
mkdir -p build/tools build/ccmm

curl -fL 'https://repo.maven.apache.org/maven2/net/sf/saxon/Saxon-HE/12.9/Saxon-HE-12.9.jar' \
  -o build/tools/Saxon-HE-12.9.jar

curl -fL 'https://repo.maven.apache.org/maven2/org/xmlresolver/xmlresolver/5.3.3/xmlresolver-5.3.3.jar' \
  -o build/tools/xmlresolver-5.3.3.jar
```

Potom spusťte převod:

```bash
java -Djavax.xml.accessExternalDTD= -cp 'build/tools/*' net.sf.saxon.Transform \
  -dtd:off \
  -s:examples/datacite \
  -xsl:asep-to-ccmm.xsl \
  -o:build/ccmm \
  metadata-date=2026-12-14
```

Nově vytvořená XML najdete v `build/ccmm`. Přiložené výstupy v `examples/ccmm` tak můžete použít k porovnání. Datum `2026-12-14` zadejte při opakování převodu příkladů. Pro nový převod použijte datum vytvoření nebo poslední změny výsledných metadat CCMM.

Pokud chcete převést jediný soubor, zadejte jeho cestu místo `-s:examples/datacite` a cestu k výslednému XML místo `-o:build/ccmm`. U nového exportu přidejte do `config/distributions.xml` ověřené údaje o souborech a přístupu pod odpovídajícím DOI. Bez těchto údajů se převod zastaví.

## Jak ověřit výsledky

Všech deset přiložených výstupů prošlo kontrolou proti XML schématu CCMM 2.0.0. Výsledek pro každý záznam je v [přehledu ověření](docs/overeni.tsv).

Chcete-li kontrolu příkladů zopakovat, potřebujete Python 3 a schéma CCMM. První příkaz stáhne kopii schématu do složky `build/CCMM`.

```bash
mkdir -p build
git clone --depth 1 --branch v2.0.0 https://github.com/techlib/CCMM.git build/CCMM

python3 -m venv .venv
.venv/bin/python -m pip install -r requirements-validation.txt
.venv/bin/python tools/validate.py \
  --ccmm-schema build/CCMM/dataset/schema.xsd \
  --results build/ccmm
```

Ve Windows použijte `python` místo `python3` a `.venv/Scripts/python.exe` místo `.venv/bin/python`. Jestli chcete zkontrolovat už přiložené výstupy bez nového převodu, vynechte celý parametr `--results build/ccmm`. Ve sloupci **CCMM 2.0.0 XSD 1.1** má být u všech deseti záznamů `OK`.

Volitelným parametrem `--datacite-schema` lze ověřit také původní XML po sjednocení jmenného prostoru. Použijte `metadata.xsd` včetně složky `include` z [distribuce DataCite 4.7](https://schema.datacite.org/meta/kernel-4.7/). Pokud některý vzdálený import schématu CCMM není dostupný, validátoru lze předat jeho místní kopii pomocí parametru `--uri-map URL=CESTA`.
