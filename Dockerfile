# EDITION KNOB (edition-agnostic): set IRIS_IMAGE to your edition's tag
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/iris:2026.3
ARG IRIS_IMAGE=containers.intersystems.com/intersystems/irishealth:2026.3
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/iris-community:2026.3
#ARG IRIS_IMAGE=containers.intersystems.com/intersystems/irishealth-community:2026.3
FROM ${IRIS_IMAGE}

WORKDIR /opt/fhir-hackathon-2027

# CUSTOMIZE: set your timezone (EET-2 = Finland time, EET-3 = Finland summer time).
ENV TZ=EET-2

# Copy build-phase files.
COPY build/ /opt/fhir-hackathon-2027/build/

# Copy application source code.
COPY src/ /opt/fhir-hackathon-2027/src/

# Build phase: start IRIS, merge the CPF, run the build script, then stop.
#
# ISC_CPF_MERGE_FILE is set INLINE on the build-phase `iris start` only — never as
# an image-wide ENV. The CPF's [Actions] create the FHIRSERVER database + interop
# namespace and its [Startup] sets the instance PasswordHash; all of that is a
# one-time, build-time install baked into the image. If the var were a persistent
# ENV, every runtime container start would re-merge the CPF and re-run
# CreateNamespace:Interop=1 against the already-existing healthcare namespace,
# re-triggering HS Foundation namespace activation (re-bootstrapping FHIR metadata)
# on every boot — slow and, under disk pressure, a source of <FILEFULL> corruption.
# Runtime per-start work belongs in startup/startup.script instead.

# Plain version (no BuildKit secret support) — equivalent when no key is supplied:

#RUN ISC_CPF_MERGE_FILE=/opt/fhir-hackathon-2027/build/build.cpf iris start IRIS && \
#    ./build/build.sh && \
#    iris stop IRIS quietly

RUN --mount=type=secret,id=iris_key,target=/usr/irissys/mgr/iris.key \
	ISC_CPF_MERGE_FILE=/opt/fhir-hackathon-2027/build/build.cpf iris start IRIS && \
	./build/build.sh && \
	iris stop IRIS quietly