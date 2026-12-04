# The image of the irulescan release: its "dev" flavor has irulescan, bash and busybox.
# Pinned by digest; to move to a new release, see "Updating irulescan" in README.md.
ARG IRULESCAN_IMAGE=ghcr.io/simonkowallik/irulescan:3.1.0-dev@sha256:fd031d09241cb76648f5cfb70b2b457a4446aa2591c0e17297f545668d76e2d2
FROM ${IRULESCAN_IMAGE}

# GitHub runs Docker actions as the image's user and expects root: the workspace and the
# files of GITHUB_OUTPUT belong to the runner's user. The irulescan images run as uid 1000.
USER root

COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
