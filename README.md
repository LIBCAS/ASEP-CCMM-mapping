# ASEP DataCite → CCMM 2.0.0

Profil převádí deset XML exportů repozitáře ASEP do XML modelu CCMM 2.0.0. Vstup může používat jmenný prostor ASEP `http://datacite.org/schema/kernel-4e` nebo standardní DataCite `http://datacite.org/schema/kernel-4`. Každý vstup má stejnojmenný výstup v adresáři [examples/ccmm](examples/ccmm/).

| Soubor | Obsah |
|---|---|
| [asep-to-ccmm.xsl](asep-to-ccmm.xsl) | Transformace XSLT 3.0 pro profil ASEP |
| [examples/datacite](examples/datacite/) | Původní dodaná XML |
| [examples/ccmm](examples/ccmm/) | Vygenerované záznamy CCMM |
| [config/vocabularies.xml](config/vocabularies.xml) | Použité pojmy, jejich IRI a jazykové popisky |
| [config/distributions.xml](config/distributions.xml) | Podklady ke stažitelným souborům, jejich velikosti a přístupu |
| [docs/mapovani.md](docs/mapovani.md) | Mapovací pravidla, zdroje, předpoklady a rozsah |
| [docs/overeni.tsv](docs/overeni.tsv) | Výsledek validace pro každý záznam |

## Převod

Příkazy spusťte z kořene balíčku. Ověřená verze procesoru je [Saxon-HE 12.9](https://www.saxonica.com/download/java.xml) s Java 11 nebo novější. Nastavte `SAXON_CP` na classpath distribuce Saxonu včetně XML Resolveru. Pro reprodukci příkladů použijte datum `2026-12-14`. Pro nový převod použijte datum vytvoření nebo poslední změny výsledného záznamu CCMM.

```sh
mkdir -p build/ccmm
java -Djavax.xml.accessExternalDTD= -cp "$SAXON_CP" net.sf.saxon.Transform \
  -dtd:off -s:examples/datacite -xsl:asep-to-ccmm.xsl \
  -o:build/ccmm metadata-date=2026-12-14
```

K převodu jednoho záznamu použijte `-s:cesta/vstup.xml` a `-o:cesta/vystup.xml`. Pro další záznamy ASEP přidejte ověřený podklad podle DOI do `config/distributions.xml`, případně předejte absolutní URI jiné konfigurace jako parametr `distributions-uri`. Transformace čte oba konfigurační soubory lokálně. Stránky ani soubory repozitáře během převodu nestahuje.

## Ověření

Validátor používá XSD 1.1 z vydání CCMM `v2.0.0` a porovnává například identifikátory, pořadí autorů, data, příbuzné zdroje, licence a distribuce se vstupy. Parametr `--datacite-schema` zapíná kontrolu vstupů po normalizaci jmenného prostoru proti DataCite 4.7. Schéma DataCite stáhněte s jeho adresářem `include` z [oficiální distribuce](https://schema.datacite.org/meta/kernel-4.7/).

```sh
git clone --depth 1 --branch v2.0.0 https://github.com/techlib/CCMM.git build/CCMM
python -m venv .venv
.venv/bin/python -m pip install -r requirements-validation.txt
.venv/bin/python tools/validate.py --ccmm-schema build/CCMM/dataset/schema.xsd \
  --results build/ccmm
```

Schéma CCMM odkazuje na externí závislosti včetně GML a XML. Pokud je vzdálený import nedostupný, lze validátoru předat jeho původní lokální kopii pomocí opakovatelného parametru `--uri-map URL=CESTA`. Pro ověření již přiložených výstupů vynechte `--results`.

Obsah balíčku lze přidat do samostatného repozitáře nebo do podadresáře existujícího repozitáře. Relativní cesty mezi transformací, konfigurací a příklady mají zůstat zachovány.
