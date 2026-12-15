{
  lib,
  buildNimPackage,
  fetchFromCodeberg,
  nixosTests,
  unstableGitUpdater,
}:
buildNimPackage (finalAttrs: {
  pname = "shitter";
  version = "0-unstable-2026-12-12";

  src = fetchFromCodeberg {
    owner = "shitter";
    repo = "shitter";
    rev = "9a309eb2966da2659ea581470470b6396a114859";
    hash = "sha256-yr7KGAR4gdhHGxjLK2HQa5Kr0lk8ekwTHP/bRWyoU+E=";
  };

  lockFile = ./lock.json;

  patches = [ ./0001-fix-move-away-from-pcre.patch ];

  nimFlags = [
    "-d:gitHash=${finalAttrs.src.rev}"
    "-d:gitDate=1970-01-01"
  ];

  postBuild = ''
    nim compile ${toString finalAttrs.nimFlags} -r tools/gencss
    nim compile ${toString finalAttrs.nimFlags} -r tools/rendermd
  '';

  postInstall = ''
    mkdir -p $out/share/nitter
    cp -r public $out/share/nitter/public
  '';

  passthru = {
    tests = { inherit (nixosTests) nitter; };
    updateScript = unstableGitUpdater { };
  };

  meta = {
    homepage = "https://codeberg.org/shitter/shitter";
    description = "Alternative Twitter front-end";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [
      erdnaxe
      infinidoge
    ];
    mainProgram = "nitter";
  };
})
