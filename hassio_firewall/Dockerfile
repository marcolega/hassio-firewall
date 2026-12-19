FROM alpine:3.21
RUN apk add --no-cache nftables jq
COPY run.sh /
RUN chmod 755 /run.sh
CMD ["/run.sh"]
