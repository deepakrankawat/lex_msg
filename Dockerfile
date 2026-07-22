FROM mattermost/mattermost-enterprise-edition:11.7.0

# Copy customized server binaries with correct ownership (UID 2000, GID 2000)
COPY --chown=2000:2000 server/bin/mattermost /mattermost/bin/mattermost
COPY --chown=2000:2000 server/bin/mmctl /mattermost/bin/mmctl

# Copy customized templates and i18n with correct ownership
COPY --chown=2000:2000 server/templates /mattermost/templates
COPY --chown=2000:2000 server/i18n /mattermost/i18n

# Copy customized webapp client assets (including the plugins folder) with correct ownership
COPY --chown=2000:2000 webapp/channels/dist /mattermost/client
