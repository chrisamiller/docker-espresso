Dockerfile for https://github.com/Xinglab/espresso, pushed to dockerhub - chrisamiller/espresso

- ESPRESSO v1.6.0 (set with `--build-arg ESPRESSO_VERSION=...`), at `/docker_data/espresso`, with `src/` on `PATH`.
- The conda env (`requirements.yml`) is on `PATH`, so no `conda activate` is needed.
- Includes the compiled Parasail Perl module (v2.6.2), which ESPRESSO_C needs for its default Smith-Waterman realignment (without it, C only runs with `--blast`).

Build (amd64 only):

```bash
docker build --platform linux/amd64 -t chrisamiller/espresso:1.6.0 -t chrisamiller/espresso:latest .
```
