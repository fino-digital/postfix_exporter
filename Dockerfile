FROM golang:1.26 AS builder
WORKDIR /src

COPY go.mod go.sum ./

RUN go mod download
RUN go mod verify

COPY . .

# Force the go compiler to use modules
ENV GO111MODULE=on
ENV GOOS=linux
ENV GOARCH=amd64
# nosystemd + nodocker: the exporter reads postfix logs from a file, so neither
# the systemd (cgo/libsystemd) nor the docker log source is compiled in. This
# keeps the binary static and drops the docker/docker & docker/distribution
# dependency trees along with their CVEs.
RUN CGO_ENABLED=0 go test -tags nosystemd,nodocker
RUN CGO_ENABLED=0 go build -a -tags nosystemd,nodocker -o /bin/postfix_exporter .

FROM gcr.io/distroless/static:nonroot
EXPOSE 9154
WORKDIR /
COPY --from=builder /bin/postfix_exporter /bin/
USER nonroot:nonroot
ENTRYPOINT ["/bin/postfix_exporter"]
