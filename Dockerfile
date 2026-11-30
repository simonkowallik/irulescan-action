# The image of the irulescan release: its "dev" flavor has irulescan, bash and busybox.
# Pinned by digest; to move to a new release, see "Updating irulescan" in README.md.
ARG IRULESCAN_IMAGE=ghcr.io/simonkowallik/irulescan:3.1.0-dev
FROM ${IRULESCAN_IMAGE}

# GitHub runs Docker actions as the image's user and expects root: the workspace and the
# files of GITHUB_OUTPUT belong to the runner's user. The irulescan images run as uid 1000.
USER root

COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
