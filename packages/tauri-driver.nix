{
  rustPlatform,
  fetchCrate,
  lib,
}:

rustPlatform.buildRustPackage rec {
  pname = "tauri-driver";
  version = "2.2.0";

  src = fetchCrate {
    inherit version pname;
    hash = "sha256-zghidiy86BcJM/scEvX5W5P+g0+rGQEVh2bo8FSs0y8=";
  };

  cargoHash = "sha256-p4RZTjfFhz+mdsw16egKMLdra7wceuXZjZo7osCR7BM=";

  meta = {
    description = "Tauri driver";
    homepage = "https://github.com/tauri-apps/tauri";
    license = lib.licenses.mit;
  };
}
