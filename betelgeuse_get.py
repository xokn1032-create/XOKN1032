
from astroquery.eso import Eso
from astropy.coordinates import SkyCoord
from astropy.io import fits
from astropy.visualization import (
    ImageNormalize, ZScaleInterval
)
import astropy.units as u
import matplotlib.pyplot as plt

# 1. Find Betelgeuse
star = SkyCoord.from_name("Betelgeuse")

# 2. Search ESO for SPHERE observations
eso = Eso()

table = eso.query_main(
    "SPHERE",
    cone_ra=star.ra.deg,
    cone_dec=star.dec.deg,
    cone_radius=(30 * u.arcsec).to(u.deg).value
)

# 3. Download an observation
data_files = eso.retrieve_data(
    table["dp_id"][:1],
    destination="./betelgeuse_data/"
)

# 4. Open the FITS file
with fits.open(data_files[0]) as hdul:

    image_data = None

    for hdu in hdul:
        if (hdu.data is not None
                and getattr(hdu.data, "ndim", 0) == 2):
            image_data = hdu.data
            break

    if image_data is None:
        print("No 2D image found in this FITS file.")
    else:
        # 5. Display the image
        norm = ImageNormalize(
            image_data,
            interval=ZScaleInterval()
        )

        plt.figure(figsize=(9, 7))
        plt.imshow(
            image_data,
            origin="lower",
            cmap="gray",
            norm=norm
        )
        plt.title("Betelgeuse observation")
        plt.colorbar()
        plt.show()
