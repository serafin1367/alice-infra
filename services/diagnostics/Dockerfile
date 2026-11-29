FROM node:22-alpine
WORKDIR /app
COPY --chown=root:root --chmod=0644 server.js .
USER node
RUN test -r /app/server.js && node --check /app/server.js
EXPOSE 8099
CMD ["node", "server.js"]
