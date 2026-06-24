# Registar Doprinosa sa Multi-Maintainer Odobrenjem

Pametni ugovor koji omogućava decentralizovano upravljanje doprinosima na projektima putem glasanja maintainera.  
Ugovor eliminiše potrebu za centralizovanim autoritetom i obezbeđuje nepromenljivu, javno dostupnu evidenciju rada programera.

---

## Funkcionalnosti

- **Super-admin**:
  - Dodaje nove projekte sa početnim skupom maintainera i kvorumom
  - Dodaje / uklanja maintainere
  - Menja prag odobrenja
  - Deaktivira projekat
  - Menja super-admina

- **Developer**:
  - Prijavljuje doprinos za aktivni projekat

- **Maintainer**:
  - Glasa za odobravanje ili odbijanje doprinosa
  - Kada broj glasova "za" ili "protiv" dostigne prag, doprinos se finalizuje (potvrđen / odbijen)
  - Jedan maintainer može dati samo **jedan glas** po doprinosu (bilo za ili protiv)

- **Javni uvid**:
  - Dohvatanje informacija o projektima, maintainerima, doprinosima i statusima

---

## Korišćenje

### 1. **Super-admin** vrši deployment ugovora
### 2. **Super-admin** dodaje projekat, njegove maintainere i kvorum
### 3. Developer prijavljuje svoj doprinos
### 4. Maintaineri glasaju (odobravaju ili odbijaju doprinos)

---

## Tehnologije

| Tehnologija | Namena |
| :--- | :--- |
| **Solidity** | Glavni programski jezik za pisanje pametnog ugovora |
| **Ethereum** | Blockchain platforma na kojoj se ugovor izvršava |
| **Remix IDE** | Okruženja za razvoj, testiranje i deploy ugovora |
