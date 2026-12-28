# Ruby 1.9.3 has no official image that current Docker can pull, so build it
# from source on Debian 8, which still ships the OpenSSL 1.0 it needs.
FROM --platform=linux/amd64 debian/eol:jessie

RUN apt-get -o Acquire::Check-Valid-Until=false update \
 && apt-get install -y --force-yes --no-install-recommends \
      build-essential ca-certificates curl file imagemagick nodejs \
      libffi-dev libreadline-dev libsqlite3-dev libssl-dev libyaml-dev zlib1g-dev

RUN curl -fsSL https://cache.ruby-lang.org/pub/ruby/1.9/ruby-1.9.3-p551.tar.gz -o /tmp/ruby.tar.gz \
 && echo "bb5be55cd1f49c95bb05b6f587701376b53d310eb1bb7c76fbd445a1c75b51e8  /tmp/ruby.tar.gz" | sha256sum -c - \
 && tar -xzf /tmp/ruby.tar.gz -C /tmp \
 && cd /tmp/ruby-1.9.3-p551 \
 && ./configure --disable-install-doc \
 && make -j"$(nproc)" && make install \
 && rm -rf /tmp/ruby*

RUN gem install bundler -v 1.17.3 --no-ri --no-rdoc

# Node 16 runs the browser tests; it is the newest line that works with this
# system's libraries. The assets use the older Node installed above.
RUN curl -fsSL https://nodejs.org/dist/v16.20.2/node-v16.20.2-linux-x64.tar.xz -o /tmp/node.tar.xz \
 && echo "874463523f26ed528634580247f403d200ba17a31adf2de98a7b124c6eb33d87  /tmp/node.tar.xz" | sha256sum -c - \
 && tar -xJf /tmp/node.tar.xz -C /usr/local --strip-components=1 --exclude='*.md' --exclude=LICENSE \
 && rm /tmp/node.tar.xz

# Gems and their executables live in one volume, so they survive across runs.
ENV LANG=C.UTF-8 \
    GEM_HOME=/bundle \
    GEM_PATH=/bundle:/usr/local/lib/ruby/gems/1.9.1 \
    PATH=/bundle/bin:$PATH
WORKDIR /app
