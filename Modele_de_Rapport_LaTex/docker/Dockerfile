# Image Docker qui compile les rapports LaTeX (travelhub-tex:latest).
#
# Aucun de nos postes n'a de distribution TeX. Cette image contient TeX Live (schéma
# « medium »), les paquets du modèle de rapport et latexmk. scripts/build-report.ps1 la
# construit si elle manque, puis compile le rapport dans une copie temporaire.
#
# Construction à la main, depuis la racine du dépôt :
#   docker build -t travelhub-tex:latest Modele_de_Rapport_LaTex/docker
#
# Nous gardons l'étiquette latest-medium. tlmgr installe les paquets depuis le miroir CTAN
# de l'année en cours, et il refuse une installation TeX Live d'une année plus ancienne.
# Une image figée sur 2026 ne pourrait donc plus installer ses paquets en 2027.
FROM texlive/texlive:latest-medium

# Collections utilisées par includes.tex et ajouts.tex : paquets de mise en page
# (latexextra), polices Charter et cm-super (fontsrecommended), césure et babel en
# français (langfrench), TikZ (pictures). Les paquets nommés ensuite sont déjà dans ces
# collections pour la plupart. Nous les listons quand même, car le modèle en a besoin et
# tlmgr ignore un paquet déjà installé. kpfonts et doublestroke (dsfont) n'y sont pas.
RUN tlmgr update --self \
 && tlmgr install \
      collection-latexextra collection-fontsrecommended collection-langfrench collection-pictures \
      textpos fncylab units stackengine todonotes ntheorem subfigure tcolorbox environ \
      trimspaces kpfonts charter cm-super babel-french hyphen-french pgf booktabs tools \
      float epstopdf epstopdf-pkg doublestroke ec \
 && rm -rf /usr/local/texlive/*/tlpkg/backups/* /tmp/*

# pdftoppm (poppler-utils) transforme une page du PDF en image, pour la relire sans
# ouvrir le PDF.
RUN apt-get update \
 && apt-get install -y --no-install-recommends poppler-utils \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /doc
