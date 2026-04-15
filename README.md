# Read BK Connect BKC-files in Matlab
## Examples:
#### Read file, using BKC structure:
[success, S] = dataio.pulse.bkc.read(filepath);
#### Read and convert file, according to the [Tamara data specification](https://www.tamara.app/tamaraFileSpecification.pdf):
[S, errorMessage] = dataio.pulse.bkc.import(filepath);
\
\
\
License: BSD 3-Clause, see LICENSE for details
\
\
Copyright (c) 2026, NVH Group AB. All rights reserved.
\
\
[![View read B&K PTI files on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://mathworks.com/matlabcentral/fileexchange/182257-read-bk-connect-bkc-files)
