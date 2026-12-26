{
  lib,
  buildNimPackage,
  fetchFromCodeberg,
  nixosTests,
  unstableGitUpdater,
}:
buildNimPackage (finalAttrs: {
  pname = "shitter";
  version = "2026.12.26";

  src = fetchFromCodeberg {
    owner = "shitter";
    repo = "shitter";
    tag = finalAttrs.version;
    hash = "sha256-K0lBEtRvirt6RmwK3p75yGobikLMeh4IR0BnAuwJcu8=";
  };

  lockFile = ./lock.json;

  patches = [ ./0001-chore-replace-markdown-with-re2-compatible-dep.patch ];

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
