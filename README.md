# Read BK Connect BKC-files in Matlab
## Examples:
#### Read file, using PTI structure:
[success, S] = dataio.pulse.bkc.read(filepath);
#### Read and convert file, according to the [Tamara data specification](https://www.tamara.app/tamaraFileSpecification.pdf):
[success, S] = dataio.pulse.bkc.import(filepath);
\
\
\
License: BSD 3-Clause, see LICENSE for details
\
\
Copyright (c) 2025, NVH Group AB. All rights reserved.
\
\
