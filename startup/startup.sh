#!/bin/bash

# exit immediately if any command fails (returns non-zero exit code)
set -e

iris session IRIS < /opt/fhir-hackathon-2027/startup/startup.script
