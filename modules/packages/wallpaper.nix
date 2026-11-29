{ inputs, ... }:
{
  # packages.wallpaper: the NULL wallpaper (apex brand/) as one macOS
  # light/dark HEIC. macOS swaps the two images itself when the appearance
  # changes; nothing runs, so nothing lags. Method: two images in one HEIC,
  # and the XMP property apple_desktop:apr (a binary plist: l = light image,
  # d = dark image, by index) on the first one.
  perSystem =
    { pkgs, ... }:
    {
      packages.wallpaper =
        pkgs.runCommand "NULL.heic"
          {
            nativeBuildInputs = [
              pkgs.libheif
              pkgs.exiv2
            ];
            # plistlib: {"l": 1, "d": 0}, binary
            apr = "YnBsaXN0MDDSAQIDBFFsUWQQARAACA0PERMAAAAAAAABAQAAAAAAAAAFAAAAAAAAAAAAAAAAAAAAFQ==";
          }
          ''
            cp ${inputs.apex}/brand/png/wallpaper-light.png light.png
            chmod u+w light.png
            cat > light.xmp <<EOF
            <?xpacket?>
            <x:xmpmeta xmlns:x="adobe:ns:meta">
            <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
            <rdf:Description xmlns:apple_desktop="http://ns.apple.com/namespace/1.0/"
              apple_desktop:apr="$apr"/>
            </rdf:RDF>
            </x:xmpmeta>
            EOF
            # exiv2 -i X: insert light.xmp (same base name) into light.png;
            # heif-enc keeps the XMP of the first image
            exiv2 -i X in light.png
            heif-enc -q 95 light.png ${inputs.apex}/brand/png/wallpaper-dark.png -o $out
          '';
    };
}
